using System.Data;
using Arbiochem.Cinema.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Cinema.Services;

/// <summary>Port du calendrier, du plan et de la réservation Java. La vente APJ n'est pas encore portée.</summary>
public sealed partial class CinemaService(string connectionString)
{
    public sealed record SeanceInfo(string Id, string Film, string Salle, DateTime Debut,
        DateTime Fin, string Statut, int BilletsVendus, decimal TotalVendu);
    public sealed record PlaceInfo(string Id, string Code, string IdRangee, string Rangee,
        int Ordre, int Numero, decimal? PrixActuel, decimal? PrixApplique,
        string Statut, string? IdReservation);

    private OracleConnection Ouvrir()
    {
        var connection = new OracleConnection(connectionString);
        connection.Open();
        return connection;
    }

    private static OracleCommand Command(OracleConnection connection, OracleTransaction? transaction,
        string sql, params (string Name, object? Value)[] parameters)
    {
        var command = connection.CreateCommand();
        command.BindByName = true;
        command.Transaction = transaction;
        command.CommandText = sql;
        foreach (var (name, value) in parameters)
            command.Parameters.Add(new OracleParameter(name, value ?? DBNull.Value));
        return command;
    }

    private static string ProchainId(OracleConnection connection, OracleTransaction transaction,
        string sequence, string prefix)
    {
        using var command = Command(connection, transaction, $"select {sequence}.nextval from dual");
        return prefix + Convert.ToInt64(command.ExecuteScalar()).ToString("D6");
    }

    public IReadOnlyList<SeanceInfo> ListerSeances()
    {
        using var connection = Ouvrir();
        using var command = Command(connection, null,
            "select s.id,f.titre,sa.nom,s.date_debut,s.date_fin,s.statut,"
          + "(select count(*) from cinema_billet b where b.idseance=s.id and b.statut='VENDUE'),"
          + "(select nvl(sum(b.prix_applique),0) from cinema_billet b where b.idseance=s.id and b.statut='VENDUE') "
          + "from cinema_seance s join cinema_film f on f.id=s.idfilm "
          + "join cinema_salle sa on sa.id=s.idsalle where s.etat=1 order by s.date_debut,s.id");
        using var reader = command.ExecuteReader();
        var result = new List<SeanceInfo>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1), reader.GetString(2),
            reader.GetDateTime(3), reader.GetDateTime(4), reader.GetString(5),
            reader.GetInt32(6), reader.GetDecimal(7)));
        return result;
    }

    public IReadOnlyList<PlaceInfo> ChargerPlan(string idSeance)
    {
        if (string.IsNullOrWhiteSpace(idSeance)) return [];
        using var connection = Ouvrir();
        using var command = Command(connection, null,
            "select p.id,p.code,r.id,r.code,r.ordre_affichage,p.numero,"
          + "(select td.prix from cinema_tarif_date td where td.idfilm=s.idfilm and td.idrangee=r.id "
          + "and td.date_effet<=s.date_debut and td.date_effet=(select max(t2.date_effet) "
          + "from cinema_tarif_date t2 where t2.idfilm=td.idfilm and t2.idrangee=td.idrangee "
          + "and t2.date_effet<=s.date_debut)),nvl(b.statut,'DISPONIBLE'),b.prix_applique,b.idreservation "
          + "from cinema_seance s join cinema_rangee r on r.idsalle=s.idsalle and r.etat=1 "
          + "join cinema_place p on p.idrangee=r.id and p.etat=1 "
          + "left join cinema_billet b on b.idseance=s.id and b.idplace=p.id "
          + "and b.statut in ('RESERVEE','VENDUE') where s.id=:id "
          + "order by r.ordre_affichage,p.numero", ("id", idSeance));
        using var reader = command.ExecuteReader();
        var result = new List<PlaceInfo>();
        while (reader.Read())
        {
            decimal? normal = reader.IsDBNull(6) ? null : reader.GetDecimal(6);
            decimal? applique = reader.IsDBNull(8) ? normal : reader.GetDecimal(8);
            result.Add(new(reader.GetString(0), reader.GetString(1), reader.GetString(2),
                reader.GetString(3), reader.GetInt32(4), reader.GetInt32(5), normal,
                applique, reader.GetString(7), reader.IsDBNull(9) ? null : reader.GetString(9)));
        }
        return result;
    }

    public string CreerSeance(string idFilm, string idSalle, DateTime debut)
    {
        if (string.IsNullOrWhiteSpace(idFilm) || string.IsNullOrWhiteSpace(idSalle))
            throw new ArgumentException("Film et salle obligatoires.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var lockSalle = Command(connection, transaction,
                "select id from cinema_salle where id=:id and etat=1 for update", ("id", idSalle)))
            using (var reader = lockSalle.ExecuteReader())
                if (!reader.Read()) throw new InvalidOperationException("Salle active introuvable.");
            int duree;
            using (var film = Command(connection, transaction,
                "select duree_minutes from cinema_film where id=:id and etat=1", ("id", idFilm)))
                duree = Convert.ToInt32(film.ExecuteScalar() ?? throw new InvalidOperationException("Film introuvable."));
            var fin = debut.AddMinutes(duree);
            using (var conflit = Command(connection, transaction,
                "select count(*) from cinema_seance where idsalle=:salle and statut='PROGRAMMEE' "
              + "and date_debut<:fin and date_fin>:debut",
                ("salle", idSalle), ("fin", fin), ("debut", debut)))
                if (Convert.ToInt32(conflit.ExecuteScalar()) > 0)
                    throw new InvalidOperationException("La salle est déjà occupée sur ce créneau.");
            string id = ProchainId(connection, transaction, "SEQ_CINEMA_SEANCE", "SEANCE");
            using (var insert = Command(connection, transaction,
                "insert into cinema_seance(id,idfilm,idsalle,date_debut,date_fin,statut,etat) "
              + "values(:id,:film,:salle,:debut,:fin,'PROGRAMMEE',1)",
                ("id", id), ("film", idFilm), ("salle", idSalle), ("debut", debut), ("fin", fin)))
                insert.ExecuteNonQuery();
            transaction.Commit();
            return id;
        }
        catch { transaction.Rollback(); throw; }
    }

    public string Reserver(string idSeance, string idClient, IReadOnlyCollection<string> idsPlaces,
        string utilisateur, string token)
    {
        var ids = idsPlaces.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim())
            .Distinct(StringComparer.Ordinal).OrderBy(x => x, StringComparer.Ordinal).ToArray();
        if (string.IsNullOrWhiteSpace(idSeance) || string.IsNullOrWhiteSpace(idClient)
            || ids.Length == 0 || ids.Length > 50 || string.IsNullOrWhiteSpace(token))
            throw new ArgumentException("Séance, client, places et jeton obligatoires.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var existing = Command(connection, transaction,
                "select id from cinema_reservation where token_operation=:token", ("token", token)))
                if (existing.ExecuteScalar() is string already)
                { transaction.Rollback(); return already; }
            string idFilm, idSalle;
            DateTime dateSeance;
            using (var lockSeance = Command(connection, transaction,
                "select idfilm,idsalle,date_debut from cinema_seance "
              + "where id=:id and statut='PROGRAMMEE' and etat=1 for update", ("id", idSeance)))
            using (var reader = lockSeance.ExecuteReader())
            {
                if (!reader.Read()) throw new InvalidOperationException("La séance n'est plus programmée.");
                idFilm = reader.GetString(0); idSalle = reader.GetString(1); dateSeance = reader.GetDateTime(2);
            }
            var places = new List<PlaceTarifee>();
            foreach (var placeId in ids)
            {
                using var lockPlace = Command(connection, transaction,
                    "select p.id,r.id,p.numero from cinema_place p join cinema_rangee r on r.id=p.idrangee "
                  + "where p.id=:id and p.etat=1 and r.etat=1 and r.idsalle=:salle for update of p.id",
                    ("id", placeId), ("salle", idSalle));
                using var reader = lockPlace.ExecuteReader();
                if (!reader.Read()) throw new InvalidOperationException("Place inactive ou étrangère à la salle.");
                string rangee = reader.GetString(1); int numero = reader.GetInt32(2);
                using var tarif = Command(connection, transaction,
                    "select prix from cinema_tarif_date where idfilm=:film and idrangee=:rangee "
                  + "and date_effet=(select max(date_effet) from cinema_tarif_date "
                  + "where idfilm=:film and idrangee=:rangee and date_effet<=:dateSeance)",
                    ("film", idFilm), ("rangee", rangee), ("dateSeance", dateSeance));
                object prix = tarif.ExecuteScalar() ?? throw new InvalidOperationException("Tarif absent pour la rangée.");
                places.Add(new(placeId, rangee, numero, Convert.ToDecimal(prix)));
            }
            foreach (var place in places)
            using (var occupation = Command(connection, transaction,
                "select count(*) from cinema_billet where idseance=:seance and idplace=:place "
              + "and statut in ('RESERVEE','VENDUE')", ("seance", idSeance), ("place", place.Id)))
                if (Convert.ToInt32(occupation.ExecuteScalar()) > 0)
                    throw new InvalidOperationException($"La place {place.Id} n'est plus disponible.");
            var remises = new List<RemiseCinema>();
            using (var query = Command(connection, transaction,
                "select categorie_reservee,nombre_place,categorie_remise,nombre_place_remise,valeur,id "
              + "from cinema_remise where idsalle=:salle order by id", ("salle", idSalle)))
            using (var reader = query.ExecuteReader())
                while (reader.Read()) remises.Add(new(idSalle, reader.GetString(0), reader.GetInt32(1),
                    reader.GetString(2), reader.GetInt32(3), reader.GetDecimal(4), reader.GetString(5)));
            CinemaPricing.AppliquerRemises(places, remises);
            string idReservation = ProchainId(connection, transaction, "SEQ_CINEMA_RES", "CRES");
            using (var insert = Command(connection, transaction,
                "insert into cinema_reservation(id,idseance,idclient,date_reservation,statut,token_operation,cree_par) "
              + "values(:id,:seance,:client,systimestamp,'ACTIVE',:token,:creePar)",
                ("id", idReservation), ("seance", idSeance), ("client", idClient),
                ("token", token), ("creePar", utilisateur))) insert.ExecuteNonQuery();
            foreach (var place in places)
            using (var insert = Command(connection, transaction,
                "insert into cinema_billet(id,idreservation,idseance,idplace,prix_applique,statut,date_creation) "
              + "values(:id,:reservation,:seance,:place,:prix,'RESERVEE',systimestamp)",
                ("id", ProchainId(connection, transaction, "SEQ_CINEMA_BILLET", "BIL")),
                ("reservation", idReservation), ("seance", idSeance), ("place", place.Id),
                ("prix", place.PrixApplique))) insert.ExecuteNonQuery();
            transaction.Commit();
            return idReservation;
        }
        catch (OracleException e) when (e.Number == 1)
        { transaction.Rollback(); throw new InvalidOperationException("Une place vient d'être attribuée. Rechargez le plan.", e); }
        catch { transaction.Rollback(); throw; }
    }

    public void AnnulerReservation(string idReservation)
    {
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var query = Command(connection, transaction,
                "select statut from cinema_reservation where id=:id for update", ("id", idReservation)))
                if (query.ExecuteScalar() as string != "ACTIVE")
                    throw new InvalidOperationException("Seule une réservation active peut être annulée.");
            using (var billets = Command(connection, transaction,
                "update cinema_billet set statut='ANNULEE' where idreservation=:id and statut='RESERVEE'",
                ("id", idReservation))) billets.ExecuteNonQuery();
            using (var reservation = Command(connection, transaction,
                "update cinema_reservation set statut='ANNULEE' where id=:id", ("id", idReservation)))
                reservation.ExecuteNonQuery();
            transaction.Commit();
        }
        catch { transaction.Rollback(); throw; }
    }
}
