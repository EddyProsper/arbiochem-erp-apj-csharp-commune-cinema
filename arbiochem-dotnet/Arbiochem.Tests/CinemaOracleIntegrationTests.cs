using Arbiochem.Cinema.Services;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Tests;

public sealed class CinemaOracleIntegrationTests
{
    [Fact]
    [Trait("Category", "OracleIntegration")]
    public async Task DeuxReservationsConcurrentesSurLaMemePlaceUneSeuleReussit()
    {
        string? connectionString = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return;
        var service = new CinemaService(connectionString);
        var seance = service.ListerSeances().First(s => s.Statut == "PROGRAMMEE"
            && service.ChargerPlan(s.Id).Any(p => p.Statut == "DISPONIBLE" && p.PrixActuel is not null));
        var place = service.ChargerPlan(seance.Id).First(p => p.Statut == "DISPONIBLE" && p.PrixActuel is not null);
        string client;
        using (var connection = new OracleConnection(connectionString))
        {
            connection.Open();
            using var command = new OracleCommand("select id from client where rownum=1", connection);
            client = (string)(command.ExecuteScalar() ?? throw new InvalidOperationException("Aucun client de test."));
        }
        string prefixe = "DOTNET_TEST_" + Guid.NewGuid().ToString("N");
        string[] tokens = [prefixe + "_1", prefixe + "_2"];
        try
        {
            using var depart = new ManualResetEventSlim(false);
            Task<(string? Id, Exception? Erreur)>[] tentatives = tokens.Select(token => Task.Run(() =>
            {
                depart.Wait();
                try { return (service.Reserver(seance.Id, client, [place.Id], "test-dotnet", token), (Exception?)null); }
                catch (Exception ex) { return ((string?)null, ex); }
            })).ToArray();
            depart.Set();
            var resultats = await Task.WhenAll(tentatives);
            Assert.Single(resultats, r => r.Id is not null);
            Assert.Single(resultats, r => r.Erreur is InvalidOperationException);
        }
        finally
        {
            using var connection = new OracleConnection(connectionString);
            connection.Open();
            using var transaction = connection.BeginTransaction();
            foreach (string token in tokens)
            {
                using (var billets = new OracleCommand(
                    "delete from cinema_billet where idreservation in " +
                    "(select id from cinema_reservation where token_operation=:token) and statut='RESERVEE'", connection))
                {
                    billets.Transaction = transaction;
                    billets.Parameters.Add(new OracleParameter("token", token));
                    billets.ExecuteNonQuery();
                }
                using (var reservation = new OracleCommand(
                    "delete from cinema_reservation where token_operation=:token and " +
                    "not exists(select 1 from cinema_billet where idreservation=cinema_reservation.id)", connection))
                {
                    reservation.Transaction = transaction;
                    reservation.Parameters.Add(new OracleParameter("token", token));
                    reservation.ExecuteNonQuery();
                }
            }
            transaction.Commit();
        }
    }

    [Fact]
    [Trait("Category", "OracleIntegration")]
    public void AdministrationFilmSalleTarifsRemiseEtSeance()
    {
        string? connectionString = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return;
        var service = new CinemaService(connectionString);
        string? film = null, salle = null;
        try
        {
            string suffixe = Guid.NewGuid().ToString("N")[..12];
            film = service.CreerFilm("TEST DOTNET " + suffixe, 95, "Nettoyé après test",
                "Réalisateur test", "Test", "Tous publics");
            salle = service.CreerSalle("TEST DOTNET " + suffixe, 2, 2);
            var rangees = service.ListerRangeesSalle(salle);
            Assert.Equal(2, rangees.Count);
            service.DefinirTarifsSalle(film, salle,
                rangees.ToDictionary(r => r.Id, r => r.Code == "A" ? 10_000m : 20_000m),
                new DateTime(2030, 1, 1));
            var tarifs = service.TarifsFilmSalle(film, salle, new DateTime(2030, 1, 2));
            Assert.Equal(10_000m, tarifs[rangees.Single(r => r.Code == "A").Id]);
            Assert.Equal(20_000m, tarifs[rangees.Single(r => r.Code == "B").Id]);
            service.DefinirRemisesSalle(salle, [new(salle, rangees[0].Id, 2,
                rangees[1].Id, 1, 50m)]);
            Assert.Single(service.ListerRemisesSalle(salle));
            string seance = service.CreerSeance(film, salle, new DateTime(2030, 1, 2, 14, 0, 0));
            Assert.Equal(4, service.ChargerPlan(seance).Count);
            Assert.Throws<InvalidOperationException>(() => service.RetirerSalle(salle));
            service.AnnulerSeance(seance);
            service.RetirerSalle(salle);
            Assert.DoesNotContain(service.ListerSalles(), s => s.Id == salle);
        }
        finally
        {
            using var connection = new OracleConnection(connectionString);
            connection.Open();
            using var transaction = connection.BeginTransaction();
            void Delete(string sql, string id)
            {
                using var command = new OracleCommand(sql, connection) { Transaction = transaction };
                command.Parameters.Add(new OracleParameter("id", id));
                command.ExecuteNonQuery();
            }
            if (salle is not null)
            {
                Delete("delete from cinema_remise where idsalle=:id", salle);
                Delete("delete from cinema_seance where idsalle=:id", salle);
                Delete("delete from cinema_tarif_date where idrangee in (select id from cinema_rangee where idsalle=:id)", salle);
                Delete("delete from cinema_tarif where idrangee in (select id from cinema_rangee where idsalle=:id)", salle);
                Delete("delete from cinema_place where idrangee in (select id from cinema_rangee where idsalle=:id)", salle);
                Delete("delete from cinema_rangee where idsalle=:id", salle);
                Delete("delete from cinema_salle where id=:id", salle);
            }
            if (film is not null) Delete("delete from cinema_film where id=:id", film);
            transaction.Commit();
        }
    }

    [Fact]
    [Trait("Category", "OracleIntegration")]
    public void ReservationBloqueDoubleAttributionPuisAnnulationLibereLaPlace()
    {
        string? connectionString = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return; // Test opt-in sur la base de démonstration.

        var service = new CinemaService(connectionString);
        var seance = service.ListerSeances().First(s => s.Statut == "PROGRAMMEE"
            && service.ChargerPlan(s.Id).Any(p => p.Statut == "DISPONIBLE" && p.PrixActuel is not null));
        var place = service.ChargerPlan(seance.Id).First(p => p.Statut == "DISPONIBLE" && p.PrixActuel is not null);
        string client;
        using (var connection = new OracleConnection(connectionString))
        {
            connection.Open();
            using var command = new OracleCommand("select id from client where rownum=1", connection);
            client = (string)(command.ExecuteScalar() ?? throw new InvalidOperationException("Aucun client de test."));
        }

        string token = "DOTNET_TEST_" + Guid.NewGuid().ToString("N");
        string? reservation = null;
        try
        {
            reservation = service.Reserver(seance.Id, client, [place.Id], "test-dotnet", token);
            Assert.Equal("RESERVEE", service.ChargerPlan(seance.Id).Single(p => p.Id == place.Id).Statut);
            Assert.Throws<InvalidOperationException>(() => service.Reserver(seance.Id, client,
                [place.Id], "test-dotnet", token + "_DOUBLE"));
            service.AnnulerReservation(reservation);
            Assert.Equal("DISPONIBLE", service.ChargerPlan(seance.Id).Single(p => p.Id == place.Id).Statut);
        }
        finally
        {
            // Nettoyage exclusivement du jeton du test, sans toucher aux opérations de démonstration.
            using var connection = new OracleConnection(connectionString);
            connection.Open();
            using var transaction = connection.BeginTransaction();
            using (var deleteBillets = new OracleCommand(
                "delete from cinema_billet where idreservation in " +
                "(select id from cinema_reservation where token_operation=:token) and statut<>'VENDUE'", connection))
            {
                deleteBillets.Transaction = transaction;
                deleteBillets.Parameters.Add(new OracleParameter("token", token));
                deleteBillets.ExecuteNonQuery();
            }
            using (var deleteReservation = new OracleCommand(
                "delete from cinema_reservation where token_operation=:token " +
                "and not exists(select 1 from cinema_billet where idreservation=cinema_reservation.id)", connection))
            {
                deleteReservation.Transaction = transaction;
                deleteReservation.Parameters.Add(new OracleParameter("token", token));
                deleteReservation.ExecuteNonQuery();
            }
            transaction.Commit();
        }
    }

    [Fact]
    [Trait("Category", "OracleIntegration")]
    public void ChevauchementExistanteEstRefuseSansNouvelleSeance()
    {
        string? connectionString = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return;
        using var connection = new OracleConnection(connectionString);
        connection.Open();
        using var command = new OracleCommand(
            "select idfilm,idsalle,date_debut from cinema_seance where statut='PROGRAMMEE' and rownum=1", connection);
        using var reader = command.ExecuteReader();
        if (!reader.Read()) throw new InvalidOperationException("Aucune séance de démonstration.");
        string film = reader.GetString(0), salle = reader.GetString(1);
        DateTime debut = reader.GetDateTime(2);
        reader.Close();
        Assert.Throws<InvalidOperationException>(() => new CinemaService(connectionString)
            .CreerSeance(film, salle, debut));
    }
}
