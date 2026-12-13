using Arbiochem.Cinema.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Cinema.Services;

public sealed partial class CinemaService
{
    public sealed record Choix(string Id, string Libelle);
    public sealed record RangeeInfo(string Id, string IdSalle, string Code, int Ordre);

    public IReadOnlyList<Choix> ListerFilms()
    {
        using var connection = Ouvrir();
        using var command = Command(connection, null,
            "select id,titre from cinema_film where etat=1 order by titre,id");
        using var reader = command.ExecuteReader();
        var result = new List<Choix>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1)));
        return result;
    }

    public IReadOnlyList<Choix> ListerSalles()
    {
        using var connection = Ouvrir();
        using var command = Command(connection, null,
            "select id,nom from cinema_salle where etat=1 order by nom,id");
        using var reader = command.ExecuteReader();
        var result = new List<Choix>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1)));
        return result;
    }

    public IReadOnlyList<RangeeInfo> ListerRangeesSalle(string idSalle)
    {
        using var connection = Ouvrir();
        using var command = Command(connection, null,
            "select id,idsalle,code,ordre_affichage from cinema_rangee "
          + "where idsalle=:salle and etat=1 order by ordre_affichage,id", ("salle", idSalle));
        using var reader = command.ExecuteReader();
        var result = new List<RangeeInfo>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1),
            reader.GetString(2), reader.GetInt32(3)));
        return result;
    }

    public string CreerFilm(string titre, int dureeMinutes, string? description,
        string? realisateur, string? genre, string? classification)
    {
        if (string.IsNullOrWhiteSpace(titre) || dureeMinutes <= 0)
            throw new ArgumentException("Titre et durée positive obligatoires.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            string id = ProchainId(connection, transaction, "SEQ_CINEMA_FILM", "FILM");
            using var insert = Command(connection, transaction,
                "insert into cinema_film(id,titre,duree_minutes,description,realisateur,genre,classification,etat) "
              + "values(:id,:titre,:duree,:description,:realisateur,:genre,:classification,1)",
                ("id", id), ("titre", titre.Trim()), ("duree", dureeMinutes),
                ("description", description), ("realisateur", realisateur),
                ("genre", genre), ("classification", classification));
            insert.ExecuteNonQuery();
            transaction.Commit();
            return id;
        }
        catch { transaction.Rollback(); throw; }
    }

    public string CreerSalle(string nom, int nombreRangees, int placesParRangee)
    {
        if (string.IsNullOrWhiteSpace(nom) || nombreRangees is < 1 or > 26
            || placesParRangee is < 1 or > 30)
            throw new ArgumentException("Nom, 1 à 26 rangées et 1 à 30 places par rangée obligatoires.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            string salle = ProchainId(connection, transaction, "SEQ_CINEMA_SALLE", "SALLE");
            using (var insert = Command(connection, transaction,
                "insert into cinema_salle(id,nom,etat) values(:id,:nom,1)",
                ("id", salle), ("nom", nom.Trim()))) insert.ExecuteNonQuery();
            for (int r = 0; r < nombreRangees; r++)
            {
                string code = ((char)('A' + r)).ToString();
                string rangee = ProchainId(connection, transaction, "SEQ_CINEMA_RANGEE", "RNG");
                using (var insert = Command(connection, transaction,
                    "insert into cinema_rangee(id,idsalle,code,ordre_affichage,etat) "
                  + "values(:id,:salle,:code,:ordre,1)", ("id", rangee),
                    ("salle", salle), ("code", code), ("ordre", r + 1))) insert.ExecuteNonQuery();
                for (int p = 1; p <= placesParRangee; p++)
                {
                    using var insert = Command(connection, transaction,
                        "insert into cinema_place(id,idrangee,numero,code,etat) "
                      + "values(:id,:rangee,:numero,:code,1)",
                        ("id", ProchainId(connection, transaction, "SEQ_CINEMA_PLACE", "PLC")),
                        ("rangee", rangee), ("numero", p), ("code", code + p));
                    insert.ExecuteNonQuery();
                }
            }
            transaction.Commit();
            return salle;
        }
        catch { transaction.Rollback(); throw; }
    }

    public IReadOnlyDictionary<string, decimal> TarifsFilmSalle(string idFilm, string idSalle,
        DateTime dateSeance)
    {
        using var connection = Ouvrir();
        using var query = Command(connection, null,
            "select r.id,td.prix from cinema_rangee r join cinema_tarif_date td "
          + "on td.idrangee=r.id and td.idfilm=:film and td.date_effet=(select max(t2.date_effet) "
          + "from cinema_tarif_date t2 where t2.idfilm=td.idfilm and t2.idrangee=td.idrangee "
          + "and t2.date_effet<=:dateSeance) where r.idsalle=:salle and r.etat=1",
            ("film", idFilm), ("dateSeance", dateSeance), ("salle", idSalle));
        using var reader = query.ExecuteReader();
        var result = new Dictionary<string, decimal>();
        while (reader.Read()) result.Add(reader.GetString(0), reader.GetDecimal(1));
        return result;
    }

    public void DefinirTarifsSalle(string idFilm, string idSalle,
        IReadOnlyDictionary<string, decimal> prixParRangee, DateTime dateEffet)
    {
        if (string.IsNullOrWhiteSpace(idFilm) || string.IsNullOrWhiteSpace(idSalle)
            || prixParRangee.Count == 0)
            throw new ArgumentException("Film, salle et tarifs obligatoires.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var salle = Command(connection, transaction,
                "select id from cinema_salle where id=:id and etat=1 for update", ("id", idSalle)))
                if (salle.ExecuteScalar() is null) throw new InvalidOperationException("Salle active introuvable.");
            using (var film = Command(connection, transaction,
                "select id from cinema_film where id=:id and etat=1", ("id", idFilm)))
                if (film.ExecuteScalar() is null) throw new InvalidOperationException("Film actif introuvable.");
            var attendues = new HashSet<string>(StringComparer.Ordinal);
            using (var rangees = Command(connection, transaction,
                "select id from cinema_rangee where idsalle=:salle and etat=1 for update",
                ("salle", idSalle)))
            using (var reader = rangees.ExecuteReader())
                while (reader.Read()) attendues.Add(reader.GetString(0));
            if (attendues.Count == 0 || !attendues.SetEquals(prixParRangee.Keys)
                || prixParRangee.Values.Any(p => p < 0))
                throw new ArgumentException("Toutes les rangées actives doivent avoir un prix positif ou nul.");
            foreach (var (rangee, prixBrut) in prixParRangee)
            {
                decimal prix = Math.Round(prixBrut, 2, MidpointRounding.AwayFromZero);
                using (var update = Command(connection, transaction,
                    "update cinema_tarif set prix=:prix,etat=1 where idfilm=:film and idrangee=:rangee",
                    ("prix", prix), ("film", idFilm), ("rangee", rangee)))
                {
                    if (update.ExecuteNonQuery() == 0)
                    using (var insert = Command(connection, transaction,
                        "insert into cinema_tarif(id,idfilm,idrangee,prix,etat) "
                      + "values(:id,:film,:rangee,:prix,1)",
                        ("id", ProchainId(connection, transaction, "SEQ_CINEMA_TARIF", "TAR")),
                        ("film", idFilm), ("rangee", rangee), ("prix", prix))) insert.ExecuteNonQuery();
                }
                using var version = Command(connection, transaction,
                    "merge into cinema_tarif_date d using "
                  + "(select :film idfilm,:rangee idrangee,:dateEffet date_effet from dual) x "
                  + "on (d.idfilm=x.idfilm and d.idrangee=x.idrangee and d.date_effet=x.date_effet) "
                  + "when matched then update set d.prix=:prix "
                  + "when not matched then insert (idfilm,idrangee,date_effet,prix) "
                  + "values(x.idfilm,x.idrangee,x.date_effet,:prix)",
                    ("film", idFilm), ("rangee", rangee), ("dateEffet", dateEffet),
                    ("prix", prix));
                version.ExecuteNonQuery();
            }
            transaction.Commit();
        }
        catch { transaction.Rollback(); throw; }
    }

    public IReadOnlyList<RemiseCinema> ListerRemisesSalle(string idSalle)
    {
        using var connection = Ouvrir();
        using var query = Command(connection, null,
            "select categorie_reservee,nombre_place,categorie_remise,nombre_place_remise,valeur,id "
          + "from cinema_remise where idsalle=:salle order by id", ("salle", idSalle));
        using var reader = query.ExecuteReader();
        var result = new List<RemiseCinema>();
        while (reader.Read()) result.Add(new(idSalle, reader.GetString(0), reader.GetInt32(1),
            reader.GetString(2), reader.GetInt32(3), reader.GetDecimal(4), reader.GetString(5)));
        return result;
    }

    public void DefinirRemisesSalle(string idSalle, IReadOnlyList<RemiseCinema> regles)
    {
        if (string.IsNullOrWhiteSpace(idSalle)) throw new ArgumentException("Salle obligatoire.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var salle = Command(connection, transaction,
                "select id from cinema_salle where id=:id and etat=1 for update", ("id", idSalle)))
                if (salle.ExecuteScalar() is null) throw new InvalidOperationException("Salle active introuvable.");
            var rangees = new HashSet<string>(StringComparer.Ordinal);
            using (var query = Command(connection, transaction,
                "select id from cinema_rangee where idsalle=:salle and etat=1", ("salle", idSalle)))
            using (var reader = query.ExecuteReader())
                while (reader.Read()) rangees.Add(reader.GetString(0));
            var sources = new HashSet<string>(StringComparer.Ordinal);
            foreach (var r in regles)
                if (!rangees.Contains(r.CategorieReservee) || !rangees.Contains(r.CategorieRemise)
                    || r.CategorieReservee == r.CategorieRemise || !sources.Add(r.CategorieReservee)
                    || r.NombrePlace < 1 || r.NombrePlaceRemise < 1 || r.Valeur <= 0 || r.Valeur > 100)
                    throw new ArgumentException("Règle de remise invalide.");
            using (var delete = Command(connection, transaction,
                "delete from cinema_remise where idsalle=:salle", ("salle", idSalle)))
                delete.ExecuteNonQuery();
            foreach (var r in regles)
            using (var insert = Command(connection, transaction,
                "insert into cinema_remise(id,idsalle,categorie_reservee,nombre_place,"
              + "categorie_remise,nombre_place_remise,valeur) "
              + "values(:id,:salle,:source,:seuil,:cible,:nombre,:valeur)",
                ("id", ProchainId(connection, transaction, "SEQ_CINEMA_REMISE", "REM")),
                ("salle", idSalle), ("source", r.CategorieReservee),
                ("seuil", r.NombrePlace), ("cible", r.CategorieRemise),
                ("nombre", r.NombrePlaceRemise), ("valeur", r.Valeur))) insert.ExecuteNonQuery();
            transaction.Commit();
        }
        catch { transaction.Rollback(); throw; }
    }

    public void AnnulerSeance(string idSeance)
    {
        if (string.IsNullOrWhiteSpace(idSeance)) throw new ArgumentException("Séance obligatoire.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var query = Command(connection, transaction,
                "select statut from cinema_seance where id=:id and etat=1 for update", ("id", idSeance)))
                if (query.ExecuteScalar() as string != "PROGRAMMEE")
                    throw new InvalidOperationException("Seule une séance programmée peut être annulée.");
            using (var query = Command(connection, transaction,
                "select count(*) from cinema_achat where idseance=:id", ("id", idSeance)))
                if (Convert.ToInt32(query.ExecuteScalar()) > 0)
                    throw new InvalidOperationException("Des billets ont déjà été vendus.");
            using (var query = Command(connection, transaction,
                "select count(*) from cinema_reservation where idseance=:id and statut='ACTIVE'", ("id", idSeance)))
                if (Convert.ToInt32(query.ExecuteScalar()) > 0)
                    throw new InvalidOperationException("Annulez d'abord les réservations actives.");
            using (var update = Command(connection, transaction,
                "update cinema_seance set statut='ANNULEE' where id=:id", ("id", idSeance)))
                update.ExecuteNonQuery();
            transaction.Commit();
        }
        catch { transaction.Rollback(); throw; }
    }

    public void RetirerSalle(string idSalle)
    {
        if (string.IsNullOrWhiteSpace(idSalle)) throw new ArgumentException("Salle obligatoire.");
        using var connection = Ouvrir();
        using var transaction = connection.BeginTransaction();
        try
        {
            using (var query = Command(connection, transaction,
                "select id from cinema_salle where id=:id and etat=1 for update", ("id", idSalle)))
                if (query.ExecuteScalar() is null) throw new InvalidOperationException("Salle active introuvable.");
            using (var query = Command(connection, transaction,
                "select count(*) from cinema_seance where idsalle=:id and statut<>'ANNULEE'", ("id", idSalle)))
                if (Convert.ToInt32(query.ExecuteScalar()) > 0)
                    throw new InvalidOperationException("Annulez d'abord les séances programmées de cette salle.");
            using (var query = Command(connection, transaction,
                "select count(*) from cinema_seance s where s.idsalle=:id and "
              + "(exists(select 1 from cinema_achat a where a.idseance=s.id) "
              + "or exists(select 1 from cinema_reservation r where r.idseance=s.id))", ("id", idSalle)))
                if (Convert.ToInt32(query.ExecuteScalar()) > 0)
                    throw new InvalidOperationException("Un historique de réservation ou de vente existe.");
            using (var update = Command(connection, transaction,
                "update cinema_salle set etat=0 where id=:id", ("id", idSalle)))
                update.ExecuteNonQuery();
            transaction.Commit();
        }
        catch { transaction.Rollback(); throw; }
    }
}
