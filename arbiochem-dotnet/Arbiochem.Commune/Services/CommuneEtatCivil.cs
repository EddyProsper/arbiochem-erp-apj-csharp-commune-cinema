using APJ.Core2;
using Arbiochem.Commune.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Commune.Services;

public sealed partial class CommuneService
{
    public Task<string> PreparerNaissance(string nom, string? prenom, string sexe,
        DateTime? datePrevue, string? idPere, string? idMere, string? idLogement) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(nom), "Nom de l'enfant obligatoire.");
            Require(sexe is "M" or "F", "Sexe M ou F attendu.");
            Require(idPere is null || idPere != idMere, "Le père et la mère doivent être distincts.");
            foreach (var parent in new[] { idPere, idMere }.Where(x => x is not null))
                Require(Number(c, t, "select count(*) from com_personne where id=:id", ("id", parent)) == 1,
                    "Parent introuvable.");
            if (idLogement is not null)
                Require(Number(c, t, "select count(*) from com_logement where id=:id and etat=1",
                    ("id", idLogement)) == 1, "Logement prévu introuvable.");
            string id = Id("DEC");
            Exec(c, t, "insert into com_decl_naissance(id,nom,prenom,sexe,date_prevue,idpere,idmere," +
                "idlogement,statut) values(:id,:nom,:prenom,:sexe,:dateValeur,:pere,:mere,:logement,'PREPAREE')",
                ("id", id), ("nom", nom.Trim()), ("prenom", prenom), ("sexe", sexe),
                ("dateValeur", datePrevue?.Date), ("pere", idPere), ("mere", idMere),
                ("logement", idLogement));
            return Task.FromResult(id);
        });

    public Task<string> ConfirmerNaissance(string idDeclaration, DateTime naissance,
        string lieu, string referenceActe, string? logementChoisi = null) =>
        _unit.ExecuteAsync(async (c, t) =>
        {
            Require(naissance.Date <= DateTime.Today, "La naissance réelle ne peut pas être future.");
            Require(!string.IsNullOrWhiteSpace(lieu) && !string.IsNullOrWhiteSpace(referenceActe),
                "Lieu et référence de l'acte obligatoires.");
            string nom, sexe; string? prenom, pere, mere, logement, statut;
            using (var cmd = Command(c, t,
                "select nom,prenom,sexe,idpere,idmere,idlogement,statut " +
                "from com_decl_naissance where id=:id for update", ("id", idDeclaration)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read(), "Déclaration introuvable.");
                nom = r.GetString(0); prenom = r.IsDBNull(1) ? null : r.GetString(1);
                sexe = r.GetString(2); pere = r.IsDBNull(3) ? null : r.GetString(3);
                mere = r.IsDBNull(4) ? null : r.GetString(4);
                logement = r.IsDBNull(5) ? null : r.GetString(5); statut = r.GetString(6);
            }
            Require(statut == "PREPAREE", "Naissance déjà confirmée ou annulée.");
            logement = logementChoisi ?? logement;
            Require(logement is not null, "Logement de résidence de l'enfant obligatoire.");
            Require(Number(c, t, "select count(*) from com_logement where id=:id and etat=1",
                ("id", logement)) == 1, "Logement introuvable.");
            var enfant = new Personne { Id = Id("PER"), Nom = nom, Prenom = prenom, Sexe = sexe,
                DateNaissance = naissance.Date, LieuNaissance = lieu.Trim(),
                Situation = "CELIBATAIRE", Etat = 1 };
            await CGenUtil.SaveAsync(enfant, c, t);
            foreach (var (parent, type) in new[] { (pere, "PERE"), (mere, "MERE") })
                if (parent is not null)
                {
                    var filiation = new Filiation { Id = Id("FIL"), IdEnfant = enfant.Id,
                        IdParent = parent, TypeParent = type };
                    await CGenUtil.SaveAsync(filiation, c, t);
                }
            var residence = new Residence { Id = Id("RES"), IdPersonne = enfant.Id,
                IdLogement = logement, DateEntree = naissance.Date, Motif = "Naissance", Principale = 1 };
            await CGenUtil.SaveAsync(residence, c, t);
            string naissanceId = Id("NAI");
            Exec(c, t, "insert into com_naissance(id,iddeclaration,idenfant,date_naissance,lieu,ref_acte) " +
                "values(:id,:declaration,:enfant,:dateValeur,:lieu,:ref)",
                ("id", naissanceId), ("declaration", idDeclaration), ("enfant", enfant.Id),
                ("dateValeur", naissance.Date), ("lieu", lieu.Trim()), ("ref", referenceActe.Trim()));
            Require(Exec(c, t, "update com_decl_naissance set statut='CONFIRMEE',idenfant=:enfant " +
                "where id=:id and statut='PREPAREE'", ("enfant", enfant.Id), ("id", idDeclaration)) == 1,
                "Déclaration modifiée pendant la confirmation.");
            return enfant.Id!;
        });

    private static string? ResidenceALaDate(OracleConnection c, OracleTransaction t,
        string personne, DateTime date, string? commune = null)
    {
        using var cmd = Command(c, t, "select r.idlogement from com_residence r " +
            "join com_logement l on l.id=r.idlogement join com_fokontany f on f.id=l.idfokontany " +
            "where r.idpersonne=:personne and r.principale=1 and r.date_entree<=:dateValeur " +
            "and (r.date_sortie is null or r.date_sortie>:dateValeur) " +
            "and (:commune is null or f.idcommune=:commune)",
            ("personne", personne), ("dateValeur", date.Date), ("commune", commune));
        return cmd.ExecuteScalar() as string;
    }

    public Task<string> Marier(string personne1, string personne2, DateTime date,
        string lieu, string idCommune, bool local, string? communeExterieure,
        string? referenceExterieure,
        bool habiterEnsemble, string? logementCommun) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require(personne1 != personne2, "Deux époux distincts sont nécessaires.");
            Require(!string.IsNullOrWhiteSpace(lieu), "Lieu du mariage obligatoire.");
            PersonneVivante(c, t, personne1, date);
            PersonneVivante(c, t, personne2, date);
            Require(Number(c, t, "select count(*) from com_mariage where date_divorce is null " +
                "and (idpersonne1 in (:p1,:p2) or idpersonne2 in (:p1,:p2))",
                ("p1", personne1), ("p2", personne2)) == 0, "Un époux possède déjà un mariage actif.");
            var residence1 = ResidenceALaDate(c, t, personne1, date, idCommune);
            var residence2 = ResidenceALaDate(c, t, personne2, date, idCommune);
            if (local) Require(residence1 is not null || residence2 is not null,
                "Mariage local : au moins un époux doit résider dans la commune.");
            if (!local) Require(!string.IsNullOrWhiteSpace(communeExterieure),
                "Indiquez la commune de célébration extérieure.");
            if (habiterEnsemble)
            {
                logementCommun ??= residence1 ?? residence2;
                Require(logementCommun is not null, "Choisissez le logement commun.");
                Require(Number(c, t, "select count(*) from com_logement l join com_fokontany f " +
                    "on f.id=l.idfokontany where l.id=:logement and f.idcommune=:commune",
                    ("logement", logementCommun), ("commune", idCommune)) == 1,
                    "Le logement commun doit appartenir à la commune choisie.");
            }
            string id = Id("MAR");
            var reference = local ? "ACT-" + id : referenceExterieure;
            Exec(c, t, "insert into com_mariage(id,idpersonne1,idpersonne2,date_mariage,lieu," +
                "commune_celebration,ref_acte,local) " +
                "values(:id,:p1,:p2,:dateValeur,:lieu,:commune,:ref,:local)",
                ("id", id), ("p1", personne1), ("p2", personne2), ("dateValeur", date.Date),
                ("lieu", lieu.Trim()), ("commune", local ? idCommune : communeExterieure?.Trim()),
                ("ref", reference), ("local", local ? 1 : 0));
            Exec(c, t, "update com_personne set situation='MARIE' where id in (:p1,:p2)",
                ("p1", personne1), ("p2", personne2));
            if (habiterEnsemble)
            {
                if (ResidenceALaDate(c, t, personne1, date) != logementCommun)
                    ChangerResidence(c, t, personne1, logementCommun, date, null, null, "Mariage " + id);
                if (ResidenceALaDate(c, t, personne2, date) != logementCommun)
                    ChangerResidence(c, t, personne2, logementCommun, date, null, null, "Mariage " + id);
            }
            return Task.FromResult(id);
        });

    public Task Divorcer(string idMariage, DateTime date, string? reference) =>
        _unit.ExecuteAsync((c, t) =>
        {
            string p1, p2; DateTime mariage;
            using (var cmd = Command(c, t,
                "select idpersonne1,idpersonne2,date_mariage from com_mariage " +
                "where id=:id and date_divorce is null for update", ("id", idMariage)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read(), "Mariage actif introuvable.");
                p1 = r.GetString(0); p2 = r.GetString(1); mariage = r.GetDateTime(2);
            }
            Require(date.Date >= mariage.Date, "Divorce antérieur au mariage.");
            Exec(c, t, "update com_mariage set date_divorce=:dateValeur,ref_divorce=:ref where id=:id",
                ("dateValeur", date.Date), ("ref", reference), ("id", idMariage));
            Exec(c, t, "update com_personne set situation='DIVORCE' where id in (:p1,:p2)",
                ("p1", p1), ("p2", p2));
            return Task.FromResult(true);
        });

    public Task<string> Deceder(string idPersonne, DateTime date, string lieu, string referenceActe) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(lieu) && !string.IsNullOrWhiteSpace(referenceActe),
                "Lieu et référence de l'acte de décès obligatoires.");
            PersonneVivante(c, t, idPersonne, date);
            Require(Number(c, t, "select count(*) from com_deces where idpersonne=:id",
                ("id", idPersonne)) == 0, "Décès déjà enregistré.");
            string? residence = null; DateTime? entree = null;
            using (var cmd = Command(c, t,
                "select id,date_entree from com_residence where idpersonne=:id " +
                "and date_sortie is null and principale=1 for update", ("id", idPersonne)))
            using (var r = cmd.ExecuteReader())
                if (r.Read()) { residence = r.GetString(0); entree = r.GetDateTime(1); }
            Require(residence is null || date.Date >= entree!.Value.Date, "Décès antérieur à l'entrée au logement.");
            string id = Id("DCS");
            Exec(c, t, "insert into com_deces(id,idpersonne,date_deces,lieu,ref_acte) " +
                "values(:id,:personne,:dateValeur,:lieu,:ref)",
                ("id", id), ("personne", idPersonne), ("dateValeur", date.Date),
                ("lieu", lieu.Trim()), ("ref", referenceActe.Trim()));
            Exec(c, t, "update com_personne set date_deces=:dateValeur where id=:personne",
                ("dateValeur", date.Date), ("personne", idPersonne));
            if (residence is not null)
                Exec(c, t, "update com_residence set date_sortie=:dateValeur,motif='Décès' where id=:id",
                    ("dateValeur", date.Date), ("id", residence));
            return Task.FromResult(id);
        });

    public IReadOnlyList<Choix> Declarations()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,nom||' '||nvl(prenom,'')||' — '||statut from com_decl_naissance order by id desc");
        using var r = cmd.ExecuteReader(); var list = new List<Choix>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
        return list;
    }

    public IReadOnlyList<Choix> Mariages()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select m.id,p1.nom||' '||nvl(p1.prenom,'')||' + '||p2.nom||' '||nvl(p2.prenom,'') " +
            "from com_mariage m join com_personne p1 on p1.id=m.idpersonne1 " +
            "join com_personne p2 on p2.id=m.idpersonne2 where m.date_divorce is null order by m.date_mariage desc");
        using var r = cmd.ExecuteReader(); var list = new List<Choix>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
        return list;
    }
}
