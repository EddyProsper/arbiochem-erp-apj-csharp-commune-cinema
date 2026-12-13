using APJ.Core.Persistence;
using APJ.Core2;
using Arbiochem.Commune.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Commune.Services;

public sealed partial class CommuneService(string connectionString)
{
    private readonly OracleUnitOfWork _unit = new(connectionString);
    private static string Id(string prefix) => prefix + Guid.NewGuid().ToString("N");

    private OracleConnection Ouvrir()
    {
        if (string.IsNullOrWhiteSpace(connectionString))
            throw new InvalidOperationException("Connexion Oracle communale absente.");
        var c = new OracleConnection(connectionString);
        c.Open();
        return c;
    }

    private static OracleCommand Command(OracleConnection c, OracleTransaction? t, string sql,
        params (string Name, object? Value)[] args)
    {
        var cmd = new OracleCommand(sql, c) { Transaction = t, BindByName = true };
        foreach (var (name, value) in args) cmd.Parameters.Add(new OracleParameter(name, value ?? DBNull.Value));
        return cmd;
    }

    private static int Exec(OracleConnection c, OracleTransaction t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        return cmd.ExecuteNonQuery();
    }

    private static decimal Number(OracleConnection c, OracleTransaction? t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        return Convert.ToDecimal(cmd.ExecuteScalar() ?? 0m);
    }

    private static string? Scalar(OracleConnection c, OracleTransaction? t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        var v = cmd.ExecuteScalar();
        return v is null || v == DBNull.Value ? null : Convert.ToString(v);
    }

    private static void Require(bool valid, string message)
    {
        if (!valid) throw new InvalidOperationException(message);
    }

    private static void PersonneVivante(OracleConnection c, OracleTransaction t, string id, DateTime date)
    {
        using var cmd = Command(c, t,
            "select date_naissance,date_deces from com_personne where id=:id for update", ("id", id));
        using var r = cmd.ExecuteReader();
        Require(r.Read(), "Personne introuvable.");
        Require(r.IsDBNull(0) || r.GetDateTime(0).Date <= date.Date, "Date antérieure à la naissance.");
        Require(r.IsDBNull(1) || r.GetDateTime(1).Date > date.Date, "Personne décédée à cette date.");
    }

    public IReadOnlyList<Choix> Communes()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,nom from com_commune where etat=1 order by nom");
        using var r = cmd.ExecuteReader(); var result = new List<Choix>();
        while (r.Read()) result.Add(new(r.GetString(0), r.GetString(1)));
        return result;
    }

    public IReadOnlyList<Choix> Fokontany(string? commune = null)
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select f.id,f.nom||' — '||c.nom from com_fokontany f join com_commune c on c.id=f.idcommune " +
            "where f.etat=1 and (:commune is null or f.idcommune=:commune) order by c.nom,f.nom",
            ("commune", commune));
        using var r = cmd.ExecuteReader(); var result = new List<Choix>();
        while (r.Read()) result.Add(new(r.GetString(0), r.GetString(1)));
        return result;
    }

    public IReadOnlyList<Choix> Logements(string? fokontany = null)
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select l.id,l.reference||' — '||f.nom from com_logement l " +
            "join com_fokontany f on f.id=l.idfokontany " +
            "where l.etat=1 and (:fokontany is null or l.idfokontany=:fokontany) " +
            "order by f.nom,l.reference", ("fokontany", fokontany));
        using var r = cmd.ExecuteReader(); var result = new List<Choix>();
        while (r.Read()) result.Add(new(r.GetString(0), r.GetString(1)));
        return result;
    }

    public IReadOnlyList<Choix> Personnes()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,nom||' '||nvl(prenom,'') from com_personne where etat=1 order by nom,prenom");
        using var r = cmd.ExecuteReader(); var result = new List<Choix>();
        while (r.Read()) result.Add(new(r.GetString(0), r.GetString(1).Trim()));
        return result;
    }

    public Task<string> CreerCommune(string nom, string? description, string? informations) =>
        _unit.ExecuteAsync(async (c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(nom), "Nom de commune obligatoire.");
            var item = new Arbiochem.Commune.Models.Commune { Id = Id("COM"), Nom = nom.Trim(), Description = description,
                Informations = informations, Etat = 1 };
            await CGenUtil.SaveAsync(item, c, t);
            return item.Id!;
        });

    public Task<string> CreerFokontany(string idCommune, string nom) =>
        _unit.ExecuteAsync(async (c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(nom), "Nom de fokontany obligatoire.");
            var item = new Fokontany { Id = Id("FOK"), IdCommune = idCommune,
                Nom = nom.Trim(), Etat = 1 };
            await CGenUtil.SaveAsync(item, c, t);
            return item.Id!;
        });

    public Task<string> CreerPersonne(string nom, string? prenom, string sexe,
        DateTime? naissance, string? lieu, string? cin, string? contact) =>
        _unit.ExecuteAsync(async (c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(nom), "Nom obligatoire.");
            Require(sexe is "M" or "F", "Sexe M ou F attendu.");
            Require(naissance is null || naissance.Value.Date <= DateTime.Today, "Naissance future impossible pour une personne confirmée.");
            var item = new Personne { Id = Id("PER"), Nom = nom.Trim(), Prenom = prenom,
                Sexe = sexe, DateNaissance = naissance, LieuNaissance = lieu, Cin = cin,
                Contact = contact, Situation = "CELIBATAIRE", Etat = 1 };
            await CGenUtil.SaveAsync(item, c, t);
            return item.Id!;
        });

    public Task<string> CreerLogement(string reference, string idFokontany, string? adresse,
        string? idProprietaire, decimal? latitude, decimal? longitude, string? description) =>
        _unit.ExecuteAsync(async (c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(reference), "Référence du logement obligatoire.");
            Require((latitude is null && longitude is null) || (latitude is >= -90 and <= 90 && longitude is >= -180 and <= 180),
                "Latitude et longitude doivent être toutes les deux renseignées et valides.");
            var item = new Logement { Id = Id("LOG"), Reference = reference.Trim(),
                IdFokontany = idFokontany, Adresse = adresse, IdProprietaire = idProprietaire,
                Latitude = latitude, Longitude = longitude, Description = description, Etat = 1 };
            await CGenUtil.SaveAsync(item, c, t);
            return item.Id!;
        });

    public Task ModifierLogement(string id, string? adresse, string? proprietaire,
        decimal? latitude, decimal? longitude, string? description) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require((latitude is null && longitude is null) ||
                (latitude is >= -90 and <= 90 && longitude is >= -180 and <= 180),
                "Coordonnées invalides.");
            if (!string.IsNullOrWhiteSpace(proprietaire))
                Require(Number(c, t, "select count(*) from com_personne where id=:id",
                    ("id", proprietaire)) == 1, "Propriétaire introuvable.");
            Require(Exec(c, t, "update com_logement set adresse=:adresse," +
                "idproprietaire=nvl(:proprietaire,idproprietaire),latitude=:latitude,longitude=:longitude," +
                "description=:description where id=:id and etat=1",
                ("adresse", adresse), ("proprietaire", proprietaire),
                ("latitude", latitude), ("longitude", longitude),
                ("description", description), ("id", id)) == 1,
                "Logement introuvable.");
            return Task.FromResult(true);
        });

    private static void ChangerResidence(OracleConnection c, OracleTransaction t, string personne,
        string? nouveauLogement, DateTime date, string? origine, string? destination, string? motif)
    {
        PersonneVivante(c, t, personne, date);
        string? ancienne = null; DateTime? entree = null; string? residence = null;
        using (var cmd = Command(c, t,
            "select id,idlogement,date_entree from com_residence " +
            "where idpersonne=:personne and date_sortie is null and principale=1 for update",
            ("personne", personne)))
        using (var r = cmd.ExecuteReader())
            if (r.Read()) { residence = r.GetString(0); ancienne = r.GetString(1); entree = r.GetDateTime(2); }
        Require(residence is null || date.Date >= entree!.Value.Date, "Date de déplacement antérieure à l'entrée.");
        Require(ancienne != nouveauLogement, "La personne réside déjà dans ce logement.");
        Require(ancienne is not null || nouveauLogement is not null, "Aucune résidence à quitter.");
        if (nouveauLogement is not null)
            Require(Number(c, t, "select count(*) from com_logement where id=:id and etat=1",
                ("id", nouveauLogement)) == 1, "Logement d'arrivée introuvable.");
        if (residence is not null)
            Require(Exec(c, t, "update com_residence set date_sortie=:dateValeur,motif=:motif where id=:id",
                ("dateValeur", date.Date), ("motif", motif), ("id", residence)) == 1, "Résidence introuvable.");
        if (nouveauLogement is not null)
            Exec(c, t, "insert into com_residence(id,idpersonne,idlogement,date_entree,motif,principale) " +
                "values(:id,:personne,:logement,:dateValeur,:motif,1)",
                ("id", Id("RES")), ("personne", personne), ("logement", nouveauLogement),
                ("dateValeur", date.Date), ("motif", motif));
        Exec(c, t, "insert into com_deplacement(id,idpersonne,ancien_logement,nouveau_logement," +
            "commune_origine,commune_destination,date_effective,motif) " +
            "values(:id,:personne,:ancien,:nouveau,:origine,:destination,:dateValeur,:motif)",
            ("id", Id("DEP")), ("personne", personne), ("ancien", ancienne),
            ("nouveau", nouveauLogement), ("origine", origine), ("destination", destination),
            ("dateValeur", date.Date), ("motif", motif));
    }

    public Task Deplacer(string idPersonne, string? nouveauLogement, DateTime date,
        string? communeOrigine, string? communeDestination, string? motif) =>
        _unit.ExecuteAsync((c, t) =>
        {
            ChangerResidence(c, t, idPersonne, nouveauLogement, date,
                communeOrigine, communeDestination, motif);
            return Task.FromResult(true);
        });

    public TableauBord Tableau(string idCommune, DateTime dateReference, DateTime debut, DateTime fin)
    {
        Require(fin.Date >= debut.Date, "Période invalide.");
        using var c = Ouvrir();
        const string residence = " from com_residence r join com_logement l on l.id=r.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany join com_personne p on p.id=r.idpersonne " +
            "where f.idcommune=:commune and r.principale=1 and r.date_entree<=:jour " +
            "and (r.date_sortie is null or r.date_sortie>:jour) " +
            "and (p.date_naissance is null or p.date_naissance<=:jour) " +
            "and (p.date_deces is null or p.date_deces>:jour)";
        var args = new (string, object?)[] { ("commune", idCommune), ("jour", dateReference.Date) };
        int pop = (int)Number(c, null, "select count(*)" + residence, args);
        int hommes = (int)Number(c, null, "select count(*)" + residence + " and p.sexe='M'", args);
        int femmes = pop - hommes;
        var lines = new List<PopulationLigne>();
        using (var cmd = Command(c, null,
            "select f.id,f.nom,count(r.id),sum(case when p.sexe='M' then 1 else 0 end)," +
            "sum(case when p.sexe='F' then 1 else 0 end) " + residence + " group by f.id,f.nom order by f.nom", args))
        using (var r = cmd.ExecuteReader())
            while (r.Read()) lines.Add(new(r.GetString(0), r.GetString(1), r.GetInt32(2),
                r.GetInt32(3), r.GetInt32(4)));
        int fk = (int)Number(c, null, "select count(*) from com_fokontany where idcommune=:id and etat=1", ("id", idCommune));
        int logements = (int)Number(c, null, "select count(*) from com_logement l join com_fokontany f " +
            "on f.id=l.idfokontany where f.idcommune=:id and l.etat=1", ("id", idCommune));
        string name = Scalar(c, null, "select nom from com_commune where id=:id", ("id", idCommune))
            ?? throw new InvalidOperationException("Commune introuvable.");
        var periode = new (string, object?)[] { ("commune", idCommune), ("debut", debut.Date), ("fin", fin.Date.AddDays(1)) };
        int naissances = (int)Number(c, null, "select count(*) from com_naissance n join com_residence r " +
            "on r.idpersonne=n.idenfant join com_logement l on l.id=r.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany where f.idcommune=:commune " +
            "and n.date_naissance>=:debut and n.date_naissance<:fin " +
            "and r.date_entree<=n.date_naissance and (r.date_sortie is null or r.date_sortie>n.date_naissance)", periode);
        int deces = (int)Number(c, null, "select count(*) from com_deces d join com_residence r " +
            "on r.idpersonne=d.idpersonne join com_logement l on l.id=r.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany where f.idcommune=:commune " +
            "and d.date_deces>=:debut and d.date_deces<:fin " +
            "and r.date_entree<=d.date_deces and r.date_sortie=d.date_deces", periode);
        int mariages = (int)Number(c, null, "select count(*) from com_mariage where local=1 " +
            "and commune_celebration=:commune and date_mariage>=:debut and date_mariage<:fin", periode);
        int divorces = (int)Number(c, null, "select count(*) from com_mariage where commune_celebration=:commune " +
            "and date_divorce>=:debut and date_divorce<:fin", periode);
        int arrivees = (int)Number(c, null, "select count(*) from com_deplacement d join com_logement l " +
            "on l.id=d.nouveau_logement join com_fokontany f on f.id=l.idfokontany " +
            "where f.idcommune=:commune and d.ancien_logement is null " +
            "and d.date_effective>=:debut and d.date_effective<:fin", periode);
        int departs = (int)Number(c, null, "select count(*) from com_deplacement d join com_logement l " +
            "on l.id=d.ancien_logement join com_fokontany f on f.id=l.idfokontany " +
            "where f.idcommune=:commune and d.nouveau_logement is null " +
            "and d.date_effective>=:debut and d.date_effective<:fin", periode);
        decimal actes = Number(c, null, "select nvl(sum(p.montant),0) from com_paiement p " +
            "join com_demande_acte d on d.id=p.iddemande where d.idcommune=:commune " +
            "and p.date_paiement>=:debut and p.date_paiement<:fin", periode);
        decimal impot = Number(c, null, "select nvl(sum(p.montant),0) from com_paiement p " +
            "join com_imposition i on i.id=p.idimposition join com_logement l on l.id=i.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany where f.idcommune=:commune " +
            "and p.date_paiement>=:debut and p.date_paiement<:fin", periode);
        return new(name, dateReference, pop, hommes, femmes, fk, logements,
            naissances, deces, mariages, divorces, arrivees, departs, actes, impot, lines);
    }
}
