using Arbiochem.Commune.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Commune.Services;

public sealed partial class CommuneService
{
    public sealed record DemandeInfo(string Id, string Commune, string Type, string Demandeur,
        string Concerne, int Exemplaires, decimal Tarif, decimal Montant, decimal Paye,
        string Statut, string? Vente, DateTime DateDemande);
    public sealed record ImpotInfo(string Id, string Logement, string Redevable, int Annee,
        decimal Montant, decimal Paye, string Statut, string? Vente);
    public sealed record LogementCarte(string Id, string Reference, string Fokontany,
        decimal Latitude, decimal Longitude, int Occupants);

    public IReadOnlyList<Choix> TypesActes()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,designation||' — '||to_char(tarif,'FM999G999G990D00')||' Ar' " +
            "from com_type_acte where actif=1 order by designation");
        using var r = cmd.ExecuteReader(); var list = new List<Choix>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
        return list;
    }

    public Task<string> CreerTypeActe(string designation, string? description, decimal tarif) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require(!string.IsNullOrWhiteSpace(designation), "Désignation du type obligatoire.");
            Require(tarif >= 0, "Tarif négatif interdit.");
            var id = Id("TAC");
            Exec(c, t, "insert into com_type_acte(id,designation,description,tarif,actif) " +
                "values(:id,:nom,:description,:tarif,1)",
                ("id", id), ("nom", designation.Trim()), ("description", description), ("tarif", tarif));
            return Task.FromResult(id);
        });

    public Task ModifierTarifActe(string idType, decimal tarif) => _unit.ExecuteAsync((c, t) =>
    {
        Require(tarif >= 0, "Tarif négatif interdit.");
        Require(Exec(c, t, "update com_type_acte set tarif=:tarif where id=:id and actif=1",
            ("tarif", tarif), ("id", idType)) == 1, "Type d'acte introuvable.");
        return Task.FromResult(true);
    });

    public Task<string> DemanderActe(string idCommune, string idType, string idDemandeur,
        string idConcerne, int exemplaires, string? referenceEvenement, string? justificatif,
        string? typeCin, string? remarque) => _unit.ExecuteAsync((c, t) =>
    {
        Require(exemplaires is >= 1 and <= 100, "Nombre d'exemplaires invalide.");
        Require(Number(c, t, "select count(*) from com_commune where id=:id and etat=1",
            ("id", idCommune)) == 1, "Commune introuvable.");
        foreach (var id in new[] { idDemandeur, idConcerne })
            Require(Number(c, t, "select count(*) from com_personne where id=:id", ("id", id)) == 1,
                "Demandeur ou bénéficiaire introuvable.");
        decimal tarif;
        string designation;
        using (var cmd = Command(c, t,
            "select designation,tarif from com_type_acte where id=:id and actif=1",
            ("id", idType)))
        using (var r = cmd.ExecuteReader())
        {
            Require(r.Read(), "Type d'acte inactif ou introuvable.");
            designation = r.GetString(0); tarif = r.GetDecimal(1);
        }
        if (designation.Equals("Bulletin de naissance", StringComparison.OrdinalIgnoreCase))
            Require(Number(c, t, "select count(*) from com_naissance where idenfant=:id",
                ("id", idConcerne)) == 1, "Aucune naissance confirmée pour ce bulletin.");
        var idDemande = Id("DEM");
        Exec(c, t, "insert into com_demande_acte(id,idcommune,idtype,iddemandeur,idconcerne," +
            "refevenement,date_demande,exemplaires,tarif_unitaire,montant,statut,justificatif,type_cin,remarque) " +
            "values(:id,:commune,:type,:demandeur,:concerne,:ref,sysdate,:exemplaires,:tarif," +
            ":montant,'DEMANDEE',:justificatif,:cin,:remarque)",
            ("id", idDemande), ("commune", idCommune), ("type", idType),
            ("demandeur", idDemandeur), ("concerne", idConcerne),
            ("ref", referenceEvenement), ("exemplaires", exemplaires),
            ("tarif", tarif), ("montant", tarif * exemplaires),
            ("justificatif", justificatif), ("cin", typeCin), ("remarque", remarque));
        return Task.FromResult(idDemande);
    });

    public IReadOnlyList<DemandeInfo> Demandes(string? commune = null)
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select d.id,c.nom,t.designation,p1.nom||' '||nvl(p1.prenom,'')," +
            "p2.nom||' '||nvl(p2.prenom,''),d.exemplaires,d.tarif_unitaire,d.montant," +
            "nvl((select sum(p.montant) from com_paiement p where p.iddemande=d.id),0)," +
            "d.statut,d.idvente,d.date_demande from com_demande_acte d " +
            "join com_commune c on c.id=d.idcommune join com_type_acte t on t.id=d.idtype " +
            "join com_personne p1 on p1.id=d.iddemandeur join com_personne p2 on p2.id=d.idconcerne " +
            "where (:commune is null or d.idcommune=:commune) order by d.date_demande desc,d.id desc",
            ("commune", commune));
        using var r = cmd.ExecuteReader(); var list = new List<DemandeInfo>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1), r.GetString(2),
            r.GetString(3), r.GetString(4), r.GetInt32(5), r.GetDecimal(6), r.GetDecimal(7),
            r.GetDecimal(8), r.GetString(9), r.IsDBNull(10) ? null : r.GetString(10), r.GetDateTime(11)));
        return list;
    }

    public Task<string> CreerImposition(string idLogement, string idRedevable, int annee, decimal montant) =>
        _unit.ExecuteAsync((c, t) =>
        {
            Require(annee is >= 2000 and <= 2200 && montant >= 0, "Exercice ou montant invalide.");
            Require(Number(c, t, "select count(*) from com_logement where id=:id", ("id", idLogement)) == 1,
                "Logement introuvable.");
            Require(Number(c, t, "select count(*) from com_personne where id=:id", ("id", idRedevable)) == 1,
                "Redevable introuvable.");
            var id = Id("IMP");
            Exec(c, t, "insert into com_imposition(id,idlogement,idredevable,annee,montant,statut) " +
                "values(:id,:logement,:redevable,:annee,:montant,'DUE')",
                ("id", id), ("logement", idLogement), ("redevable", idRedevable),
                ("annee", annee), ("montant", montant));
            return Task.FromResult(id);
        });

    public IReadOnlyList<ImpotInfo> Impositions(string? commune = null)
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select i.id,l.reference,p.nom||' '||nvl(p.prenom,''),i.annee,i.montant," +
            "nvl((select sum(x.montant) from com_paiement x where x.idimposition=i.id),0)," +
            "i.statut,i.idvente from com_imposition i join com_logement l on l.id=i.idlogement " +
            "join com_fokontany f on f.id=l.idfokontany join com_personne p on p.id=i.idredevable " +
            "where (:commune is null or f.idcommune=:commune) order by i.annee desc,l.reference",
            ("commune", commune));
        using var r = cmd.ExecuteReader(); var list = new List<ImpotInfo>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1), r.GetString(2),
            r.GetInt32(3), r.GetDecimal(4), r.GetDecimal(5), r.GetString(6),
            r.IsDBNull(7) ? null : r.GetString(7)));
        return list;
    }

    public IReadOnlyList<LogementCarte> Carte(string? commune, string? fokontany, DateTime jour)
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select l.id,l.reference,f.nom,l.latitude,l.longitude," +
            "(select count(*) from com_residence r join com_personne p on p.id=r.idpersonne " +
            "where r.idlogement=l.id and r.principale=1 and r.date_entree<=:jour " +
            "and (r.date_sortie is null or r.date_sortie>:jour) " +
            "and (p.date_deces is null or p.date_deces>:jour)) " +
            "from com_logement l join com_fokontany f on f.id=l.idfokontany " +
            "where l.etat=1 and l.latitude is not null and l.longitude is not null " +
            "and (:commune is null or f.idcommune=:commune) " +
            "and (:fokontany is null or f.id=:fokontany) order by f.nom,l.reference",
            ("jour", jour.Date), ("commune", commune), ("fokontany", fokontany));
        using var r = cmd.ExecuteReader(); var list = new List<LogementCarte>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1), r.GetString(2),
            r.GetDecimal(3), r.GetDecimal(4), r.GetInt32(5)));
        return list;
    }
}
