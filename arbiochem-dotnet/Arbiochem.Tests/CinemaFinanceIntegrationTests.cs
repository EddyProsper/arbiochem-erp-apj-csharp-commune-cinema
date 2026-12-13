using Arbiochem.Cinema.Services;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Tests;

public sealed class CinemaFinanceIntegrationTests
{
    [Fact]
    [Trait("Category", "OracleFinanceOptIn")]
    public void ReservationPuisValidationCreeUneFacturePayee()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("CINEMA_FINANCE_INTEGRATION") != "1") return;
        var cinema = new CinemaService(chaine);
        var seance = cinema.ListerSeances().First(s => s.Statut == "PROGRAMMEE" &&
            cinema.ChargerPlan(s.Id).Any(p => p.Statut == "DISPONIBLE" && p.PrixActuel > 0));
        var place = cinema.ChargerPlan(seance.Id).First(p => p.Statut == "DISPONIBLE" && p.PrixActuel > 0);
        string client, caisse, mode;
        using (var c = new OracleConnection(chaine))
        {
            c.Open();
            client = Lire(c, "select id from client where nvl(estactif,1)<>0 and compte is not null and rownum=1");
            caisse = Lire(c, "select id from caisse where etat=11 and nvl(actif,1)=1 " +
                "and compte is not null and id<>'CAIS001' and rownum=1");
            mode = Lire(c, "select id from modepaiement where rownum=1");
        }
        string token = "DOTNET_FINANCE_RES_" + Guid.NewGuid().ToString("N");
        string? reservation = null;
        CinemaService.AchatResultat? achat = null;
        try
        {
            reservation = cinema.Reserver(seance.Id, client, [place.Id], "0", token);
            Assert.Equal("RESERVEE", cinema.ChargerPlan(seance.Id).Single(p => p.Id == place.Id).Statut);
            achat = cinema.AcheterReservation(reservation, caisse, mode, "0", token + "_ACHAT");
            Assert.Equal(achat.Montant, achat.Paye);
            Assert.Equal(0m, achat.Reste);
            Assert.Equal("VENDUE", cinema.ChargerPlan(seance.Id).Single(p => p.Id == place.Id).Statut);
            Assert.Equal("CONVERTIE", cinema.ListerReservations().Single(r => r.Id == reservation).Statut);
            using var c = new OracleConnection(chaine);
            c.Open();
            Assert.Equal(1m, Nombre(c,
                "select count(*) from vente where id=:vente and idorigine=:achat and etat=11",
                ("vente", achat.IdVente), ("achat", achat.IdAchat)));
        }
        finally
        {
            if (achat is not null) NettoyerAchat(chaine, achat);
            if (reservation is not null)
            {
                using var c = new OracleConnection(chaine); c.Open();
                using var t = c.BeginTransaction();
                using (var b = new OracleCommand("delete from cinema_billet where idreservation=:id", c)
                    { Transaction = t })
                { b.Parameters.Add(new OracleParameter("id", reservation)); b.ExecuteNonQuery(); }
                using (var r = new OracleCommand("delete from cinema_reservation where id=:id", c)
                    { Transaction = t })
                { r.Parameters.Add(new OracleParameter("id", reservation)); r.ExecuteNonQuery(); }
                t.Commit();
            }
        }
    }

    [Fact]
    [Trait("Category", "OracleFinanceOptIn")]
    public void AchatFactureCaisseEcrituresEtDoubleVente()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("CINEMA_FINANCE_INTEGRATION") != "1") return;
        var cinema = new CinemaService(chaine);
        var seance = cinema.ListerSeances().First(s => s.Statut == "PROGRAMMEE" &&
            cinema.ChargerPlan(s.Id).Any(p => p.Statut == "DISPONIBLE" && p.PrixActuel > 0));
        var place = cinema.ChargerPlan(seance.Id).First(p => p.Statut == "DISPONIBLE" && p.PrixActuel > 0);
        string client, caisse, mode;
        using (var c = new OracleConnection(chaine))
        {
            c.Open();
            client = Lire(c, "select id from client where nvl(estactif,1)<>0 and compte is not null and rownum=1");
            caisse = Lire(c, "select id from caisse where etat=11 and nvl(actif,1)=1 " +
                "and compte is not null and id<>'CAIS001' and rownum=1");
            mode = Lire(c, "select id from modepaiement where rownum=1");
        }
        CinemaService.AchatResultat? achat = null;
        try
        {
            achat = cinema.Acheter(seance.Id, client, [place.Id], caisse, mode, "0",
                "DOTNET_FINANCE_TEST_" + Guid.NewGuid().ToString("N"));
            Assert.True(achat.Montant > 0);
            Assert.Equal(achat.Montant, achat.Paye);
            Assert.Equal(0m, achat.Reste);
            Assert.Equal("VENDUE", cinema.ChargerPlan(seance.Id).Single(p => p.Id == place.Id).Statut);
            using var c = new OracleConnection(chaine);
            c.Open();
            Assert.Equal(1m, Nombre(c, "select count(*) from liaisonpaiement where id1=:mvt and id2=:vente " +
                "and montant=:montant and etat=11", ("mvt", achat.IdMvtCaisse),
                ("vente", achat.IdVente), ("montant", achat.Montant)));
            Assert.Equal(2m, Nombre(c, "select count(*) from compta_ecriture where idobjet in (:vente,:mvt)",
                ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse)));
            Assert.Equal(2m, Nombre(c, "select count(*) from compta_sous_ecriture where compte_aux=:client " +
                "and lettrage is not null and idmere in " +
                "(select id from compta_ecriture where idobjet in (:vente,:mvt))",
                ("client", client), ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse)));
            Assert.Throws<InvalidOperationException>(() => cinema.Acheter(seance.Id, client,
                [place.Id], caisse, mode, "0", "DOTNET_DOUBLE_" + Guid.NewGuid().ToString("N")));
        }
        finally
        {
            if (achat is not null) NettoyerAchat(chaine, achat);
        }
    }

    private static string Lire(OracleConnection c, string sql)
    {
        using var cmd = new OracleCommand(sql, c);
        return cmd.ExecuteScalar() as string ?? throw new InvalidOperationException("Donnée ERP absente.");
    }

    private static decimal Nombre(OracleConnection c, string sql,
        params (string Name, object Value)[] args)
    {
        using var cmd = new OracleCommand(sql, c) { BindByName = true };
        foreach (var (n, v) in args) cmd.Parameters.Add(new OracleParameter(n, v));
        return Convert.ToDecimal(cmd.ExecuteScalar());
    }

    private static void NettoyerAchat(string chaine, CinemaService.AchatResultat achat)
    {
        using var c = new OracleConnection(chaine);
        c.Open();
        using var t = c.BeginTransaction();
        void Effacer(string sql, params (string Name, object Value)[] args)
        {
            using var cmd = new OracleCommand(sql, c) { Transaction = t, BindByName = true };
            foreach (var (n, v) in args) cmd.Parameters.Add(new OracleParameter(n, v));
            cmd.ExecuteNonQuery();
        }
        var refs = new (string Name, object Value)[]
            { ("achat", achat.IdAchat), ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse) };
        Effacer("delete from liaisonpaiement where id1=:mvt and id2=:vente", refs);
        Effacer("delete from mvtcaisseprevision where id1=:mvt", ("mvt", achat.IdMvtCaisse));
        Effacer("delete from compta_lettrage where id in (select distinct lettrage from " +
            "compta_sous_ecriture where idmere in (select id from compta_ecriture " +
            "where idobjet in (:vente,:mvt)) and lettrage is not null)",
            ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse));
        Effacer("delete from compta_sous_ecriture where idmere in (select id from compta_ecriture " +
            "where idobjet in (:vente,:mvt))", ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse));
        Effacer("delete from compta_ecriture where idobjet in (:vente,:mvt)",
            ("vente", achat.IdVente), ("mvt", achat.IdMvtCaisse));
        Effacer("delete from cinema_paiement where idachat=:achat", ("achat", achat.IdAchat));
        Effacer("delete from cinema_billet where idachat=:achat", ("achat", achat.IdAchat));
        Effacer("delete from mouvementcaisse where id=:mvt", ("mvt", achat.IdMvtCaisse));
        Effacer("delete from vente_details where idvente=:vente", ("vente", achat.IdVente));
        Effacer("delete from cinema_achat where id=:achat", ("achat", achat.IdAchat));
        Effacer("delete from vente where id=:vente", ("vente", achat.IdVente));
        t.Commit();
    }
}
