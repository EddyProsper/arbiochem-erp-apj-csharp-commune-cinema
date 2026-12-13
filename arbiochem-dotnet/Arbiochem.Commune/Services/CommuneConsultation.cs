using Arbiochem.Commune.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Commune.Services;

public sealed partial class CommuneService
{
    public sealed record LogementFiche(string Id, string Reference, string Adresse,
        string Fokontany, string Commune, string? Proprietaire, decimal? Latitude,
        decimal? Longitude, IReadOnlyList<OccupantInfo> Occupants);
    public sealed record OccupantInfo(string IdPersonne, string Nom, DateTime Entree, DateTime? Sortie);
    public sealed record DocumentInfo(string Reference, string Type, string Concerne,
        DateTime? Naissance, string? LieuNaissance, string? Pere, string? Mere,
        string Demandeur, DateTime? Delivrance, decimal Montant, decimal Paye,
        string? Commune, string? Logement);

    public PersonneFiche FichePersonne(string id)
    {
        using var c = Ouvrir();
        string nom, sexe, situation; string? prenom, cin; DateTime? naissance, deces;
        using (var cmd = Command(c, null,
            "select nom,prenom,sexe,date_naissance,date_deces,situation,cin " +
            "from com_personne where id=:id", ("id", id)))
        using (var r = cmd.ExecuteReader())
        {
            Require(r.Read(), "Personne introuvable.");
            nom = r.GetString(0); prenom = r.IsDBNull(1) ? null : r.GetString(1);
            sexe = r.GetString(2); naissance = r.IsDBNull(3) ? null : r.GetDateTime(3);
            deces = r.IsDBNull(4) ? null : r.GetDateTime(4);
            situation = r.GetString(5); cin = r.IsDBNull(6) ? null : r.GetString(6);
        }
        var residences = new List<ResidenceLigne>();
        using (var cmd = Command(c, null,
            "select l.reference,f.nom,c.nom,r.date_entree,r.date_sortie,r.motif " +
            "from com_residence r join com_logement l on l.id=r.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany " +
            "join com_commune c on c.id=f.idcommune where r.idpersonne=:id " +
            "order by r.date_entree desc", ("id", id)))
        using (var r = cmd.ExecuteReader())
            while (r.Read()) residences.Add(new(r.GetString(0), r.GetString(1),
                r.GetString(2), r.GetDateTime(3), r.IsDBNull(4) ? null : r.GetDateTime(4),
                r.IsDBNull(5) ? null : r.GetString(5)));
        List<Choix> Liens(string sql)
        {
            using var cmd = Command(c, null, sql, ("id", id));
            using var r = cmd.ExecuteReader(); var list = new List<Choix>();
            while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
            return list;
        }
        var parents = Liens("select p.id,p.nom||' '||nvl(p.prenom,'')||' ('||f.type_parent||')' " +
            "from com_filiation f join com_personne p on p.id=f.idparent where f.idenfant=:id");
        var enfants = Liens("select p.id,p.nom||' '||nvl(p.prenom,'') " +
            "from com_filiation f join com_personne p on p.id=f.idenfant where f.idparent=:id");
        var conjoints = Liens("select p.id,p.nom||' '||nvl(p.prenom,'') " +
            "from com_mariage m join com_personne p on p.id=case when m.idpersonne1=:id " +
            "then m.idpersonne2 else m.idpersonne1 end where m.date_divorce is null " +
            "and (m.idpersonne1=:id or m.idpersonne2=:id)");
        var deplacements = new List<string>();
        using (var cmd = Command(c, null,
            "select to_char(date_effective,'DD/MM/YYYY')||' : '||" +
            "nvl(ancien_logement,'Extérieur')||' → '||nvl(nouveau_logement,'Extérieur') " +
            "from com_deplacement where idpersonne=:id order by date_effective desc", ("id", id)))
        using (var r = cmd.ExecuteReader())
            while (r.Read()) deplacements.Add(r.GetString(0));
        var actes = new List<string>();
        using (var cmd = Command(c, null,
            "select t.designation||' — '||d.statut||' — '||to_char(d.date_demande,'DD/MM/YYYY') " +
            "from com_demande_acte d join com_type_acte t on t.id=d.idtype " +
            "where d.idconcerne=:id order by d.date_demande desc", ("id", id)))
        using (var r = cmd.ExecuteReader())
            while (r.Read()) actes.Add(r.GetString(0));
        return new(id, nom, prenom, sexe, naissance, deces, situation, cin,
            residences, parents, enfants, conjoints, deplacements, actes);
    }

    public LogementFiche FicheLogement(string id)
    {
        using var c = Ouvrir();
        string reference, adresse, fokontany, commune; string? proprietaire;
        decimal? latitude, longitude;
        using (var cmd = Command(c, null,
            "select l.reference,nvl(l.adresse,''),f.nom,c.nom," +
            "p.nom||' '||nvl(p.prenom,''),l.latitude,l.longitude " +
            "from com_logement l join com_fokontany f on f.id=l.idfokontany " +
            "join com_commune c on c.id=f.idcommune " +
            "left join com_personne p on p.id=l.idproprietaire where l.id=:id", ("id", id)))
        using (var r = cmd.ExecuteReader())
        {
            Require(r.Read(), "Logement introuvable.");
            reference = r.GetString(0); adresse = r.GetString(1);
            fokontany = r.GetString(2); commune = r.GetString(3);
            proprietaire = r.IsDBNull(4) ? null : r.GetString(4);
            latitude = r.IsDBNull(5) ? null : r.GetDecimal(5);
            longitude = r.IsDBNull(6) ? null : r.GetDecimal(6);
        }
        var occupants = new List<OccupantInfo>();
        using (var cmd = Command(c, null,
            "select p.id,p.nom||' '||nvl(p.prenom,''),r.date_entree,r.date_sortie " +
            "from com_residence r join com_personne p on p.id=r.idpersonne " +
            "where r.idlogement=:id order by r.date_entree desc", ("id", id)))
        using (var r = cmd.ExecuteReader())
            while (r.Read()) occupants.Add(new(r.GetString(0), r.GetString(1),
                r.GetDateTime(2), r.IsDBNull(3) ? null : r.GetDateTime(3)));
        return new(id, reference, adresse, fokontany, commune,
            proprietaire, latitude, longitude, occupants);
    }

    public DocumentInfo Document(string idDemande)
    {
        using var c = Ouvrir();
        var enfant = Scalar(c, null,
            "select idconcerne from com_demande_acte where id=:id and statut='DELIVREE'", ("id", idDemande));
        string? Parent(string type) => enfant is null ? null : Scalar(c, null,
            "select p.nom||' '||nvl(p.prenom,'') from com_filiation f " +
            "join com_personne p on p.id=f.idparent where f.idenfant=:enfant and f.type_parent=:type",
            ("enfant", enfant), ("type", type));
        var pere = Parent("PERE"); var mere = Parent("MERE");
        using var cmd = Command(c, null,
            "select d.id,t.designation,p.nom||' '||nvl(p.prenom,''),p.date_naissance," +
            "p.lieu_naissance,dem.nom||' '||nvl(dem.prenom,''),d.date_delivrance," +
            "d.montant,nvl((select sum(x.montant) from com_paiement x where x.iddemande=d.id),0)," +
            "c.nom, (select min(l.reference) from com_residence r join com_logement l " +
            "on l.id=r.idlogement where r.idpersonne=p.id and r.date_sortie is null) " +
            "from com_demande_acte d join com_type_acte t on t.id=d.idtype " +
            "join com_personne p on p.id=d.idconcerne " +
            "join com_personne dem on dem.id=d.iddemandeur " +
            "join com_commune c on c.id=d.idcommune " +
            "where d.id=:id and d.statut='DELIVREE'", ("id", idDemande));
        using var r = cmd.ExecuteReader();
        Require(r.Read(), "Document non délivré ou introuvable.");
        return new(r.GetString(0), r.GetString(1), r.GetString(2),
            r.IsDBNull(3) ? null : r.GetDateTime(3), r.IsDBNull(4) ? null : r.GetString(4),
            pere, mere, r.GetString(5),
            r.IsDBNull(6) ? null : r.GetDateTime(6), r.GetDecimal(7), r.GetDecimal(8),
            r.GetString(9), r.IsDBNull(10) ? null : r.GetString(10));
    }
}
