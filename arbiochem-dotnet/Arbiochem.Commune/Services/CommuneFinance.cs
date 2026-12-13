using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Commune.Services;

/// <summary>Facturation et caisse ERP pour les seuls actes et impôts communaux.</summary>
public sealed partial class CommuneService
{
    public sealed record FactureInfo(string IdVente, decimal Montant, decimal Paye, decimal Reste);
    public sealed record EncaissementInfo(string IdMouvement, decimal Montant,
        decimal Paye, decimal Reste);

    private static string IdEpr(OracleConnection c, OracleTransaction t, string sequence,
        string prefix, bool horodate = false)
    {
        using var cmd = Command(c, t, $"select {sequence}.nextval from dual");
        var n = Convert.ToInt64(cmd.ExecuteScalar());
        return prefix + n.ToString("D6") + (horodate ? DateTime.Now.ToString("HHmmss") : "");
    }

    public IReadOnlyList<Models.Choix> Caisses()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,nvl(val,id) from caisse where etat=11 and nvl(actif,1)=1 " +
            "and compte is not null and id<>'CAIS001' order by val,id");
        using var r = cmd.ExecuteReader(); var list = new List<Models.Choix>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
        return list;
    }

    public IReadOnlyList<Models.Choix> ModesPaiement()
    {
        using var c = Ouvrir(); using var cmd = Command(c, null,
            "select id,nvl(val,id) from modepaiement order by val,id");
        using var r = cmd.ExecuteReader(); var list = new List<Models.Choix>();
        while (r.Read()) list.Add(new(r.GetString(0), r.GetString(1)));
        return list;
    }

    private static string ClientPourPersonne(OracleConnection c, OracleTransaction t, string personne)
    {
        string? idClient; string nom;
        using (var cmd = Command(c, t,
            "select idclient,nom||' '||nvl(prenom,'') from com_personne where id=:id for update",
            ("id", personne)))
        using (var r = cmd.ExecuteReader())
        {
            Require(r.Read(), "Personne à facturer introuvable.");
            idClient = r.IsDBNull(0) ? null : r.GetString(0); nom = r.GetString(1).Trim();
        }
        if (idClient is not null) return idClient;
        Require(Number(c, t, "select count(*) from compta_compte where compte='411000'") > 0,
            "Compte client 411000 absent de l'ERP.");
        idClient = IdEpr(c, t, "SEQCLIENT", "COMCLI");
        Exec(c, t, "insert into client(id,nom,compte,estactif) values(:id,:nom,'411000',1)",
            ("id", idClient), ("nom", nom));
        Exec(c, t, "update com_personne set idclient=:client where id=:id",
            ("client", idClient), ("id", personne));
        return idClient;
    }

    private static string CreerEcriture(OracleConnection c, OracleTransaction t, string objet,
        string origine, string designation, string journal, string utilisateur)
    {
        string id = IdEpr(c, t, "SEQ_COMPTA_ECRITURE", "ECR");
        Exec(c, t, "insert into compta_ecriture(id,daty,datecomptable,exercice,designation,etat," +
            "journal,origine,idobjet,iduser) values(:id,sysdate,sysdate,:exercice,:designation,1," +
            ":journal,:origine,:objet,:userId)",
            ("id", id), ("exercice", DateTime.Today.Year), ("designation", designation),
            ("journal", journal), ("origine", origine), ("objet", objet), ("userId", utilisateur));
        return id;
    }

    private static void SousEcriture(OracleConnection c, OracleTransaction t, string ecriture,
        string compte, string? aux, decimal debit, decimal credit, string journal)
    {
        Exec(c, t, "insert into compta_sous_ecriture(id,idmere,compte,compte_aux,debit,credit," +
            "etat,journal,exercice,daty) values(:id,:mere,:compte,:aux,:debit,:credit,1," +
            ":journal,:exercice,sysdate)",
            ("id", IdEpr(c, t, "SEQ_COMPTA_SOUS_ECRITURE", "SECR")),
            ("mere", ecriture), ("compte", compte), ("aux", aux),
            ("debit", debit), ("credit", credit), ("journal", journal),
            ("exercice", DateTime.Today.Year));
    }

    private static void Equilibre(OracleConnection c, OracleTransaction t, string ecriture, decimal montant)
    {
        using var cmd = Command(c, t,
            "select nvl(sum(debit),0),nvl(sum(credit),0) from compta_sous_ecriture where idmere=:id",
            ("id", ecriture));
        using var r = cmd.ExecuteReader(); r.Read();
        Require(r.GetDecimal(0) == montant && r.GetDecimal(1) == montant,
            "Écriture comptable déséquilibrée.");
    }

    private static FactureInfo Facturer(OracleConnection c, OracleTransaction t,
        string origine, string personne, string designation, string produit,
        string compteRecette, int quantite, decimal prix, string utilisateur)
    {
        Require(quantite > 0 && prix > 0, "Facture payante attendue.");
        Require(Number(c, t, "select count(*) from as_ingredients where id=:id and actif=1 " +
            "and isvente=1", ("id", produit)) == 1, "Produit ERP communal absent.");
        Require(Number(c, t, "select count(*) from compta_compte where compte=:compte",
            ("compte", compteRecette)) > 0, "Compte de recette ERP absent.");
        var client = ClientPourPersonne(c, t, personne);
        decimal total = quantite * prix;
        string vente = IdEpr(c, t, "SEQVENTE", "VNT", true);
        string numero = "COM-" + origine;
        Exec(c, t, "insert into vente(id,designation,idmagasin,daty,datyprevu,idclient," +
            "idorigine,remarque,estprevu,fraislivraison,modepaiement,etat,numerofacture) " +
            "values(:id,:designation,'PNTVNT001',sysdate,sysdate,:client,:origine," +
            "'Facture automatique du module communal',2,0,'CREDIT',11,:numero)",
            ("id", vente), ("designation", designation), ("client", client),
            ("origine", origine), ("numero", numero));
        string detail = IdEpr(c, t, "SEQVENTEDETAILS", "VTD", true);
        Exec(c, t, "insert into vente_details(id,idvente,idproduit,idorigine,qte,iddevise," +
            "tauxdechange,designation,compte,unite,poids,ristourne,pu,remise,tva,puachat," +
            "puvente,purevient,montant,remisearbiochem,ristournearbiochem) " +
            "values(:id,:vente,:produit,:origine,:quantite,'AR',1,:designation,:compte," +
            "'UNT00005',0,0,:prix,0,0,0,:prix,0,:total,0,0)",
            ("id", detail), ("vente", vente), ("produit", produit),
            ("origine", origine), ("quantite", quantite), ("designation", designation),
            ("compte", compteRecette), ("prix", prix), ("total", total));
        Require(Number(c, t, "select montant from vente_cpl where id=:id", ("id", vente)) == total,
            "Montant de facture ERP incohérent.");
        string ecr = CreerEcriture(c, t, vente, "VNT", designation, "COMP000039", utilisateur);
        SousEcriture(c, t, ecr, compteRecette, null, 0, total, "COMP000039");
        SousEcriture(c, t, ecr, "411000", client, total, 0, "COMP000039");
        Equilibre(c, t, ecr, total);
        return new(vente, total, 0, total);
    }

    public Task<FactureInfo> ValiderDemande(string demande, string utilisateur) =>
        _unit.ExecuteAsync((c, t) =>
        {
            string personne, type; int exemplaires; decimal tarif, montant; string statut;
            string? vente;
            using (var cmd = Command(c, t,
                "select iddemandeur,idtype,exemplaires,tarif_unitaire,montant,statut,idvente " +
                "from com_demande_acte where id=:id for update", ("id", demande)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read(), "Demande introuvable.");
                personne = r.GetString(0); type = r.GetString(1); exemplaires = r.GetInt32(2);
                tarif = r.GetDecimal(3); montant = r.GetDecimal(4); statut = r.GetString(5);
                vente = r.IsDBNull(6) ? null : r.GetString(6);
            }
            Require(statut == "DEMANDEE" && vente is null, "Demande déjà validée ou facturée.");
            Require(montant == tarif * exemplaires, "Tarif figé incohérent.");
            string designation = Scalar(c, t,
                "select designation from com_type_acte where id=:id", ("id", type))!;
            FactureInfo facture;
            if (montant == 0) facture = new("", 0, 0, 0);
            else facture = Facturer(c, t, demande, personne, designation, "COM_ACTE", "706",
                exemplaires, tarif, utilisateur);
            Exec(c, t, "update com_demande_acte set statut='VALIDEE',idvente=:vente where id=:id",
                ("vente", facture.IdVente == "" ? null : facture.IdVente), ("id", demande));
            return Task.FromResult(facture);
        });

    public Task<FactureInfo> FacturerImposition(string imposition, string utilisateur) =>
        _unit.ExecuteAsync((c, t) =>
        {
            string personne, logement, statut; decimal montant; int annee; string? vente;
            using (var cmd = Command(c, t,
                "select idredevable,idlogement,annee,montant,statut,idvente " +
                "from com_imposition where id=:id for update", ("id", imposition)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read(), "Imposition introuvable.");
                personne = r.GetString(0); logement = r.GetString(1); annee = r.GetInt32(2);
                montant = r.GetDecimal(3); statut = r.GetString(4);
                vente = r.IsDBNull(5) ? null : r.GetString(5);
            }
            Require(statut == "DUE" && vente is null, "Imposition déjà facturée ou annulée.");
            var reference = Scalar(c, t, "select reference from com_logement where id=:id",
                ("id", logement)) ?? logement;
            if (montant == 0)
            {
                Exec(c, t, "update com_imposition set statut='PAYEE' where id=:id", ("id", imposition));
                return Task.FromResult(new FactureInfo("", 0, 0, 0));
            }
            // Le plan comptable ERP ne contient pas de compte fiscal 731 : 758 est un compte
            // de démonstration configurable à remplacer avant un usage comptable réel.
            var facture = Facturer(c, t, imposition, personne,
                $"Hetra trano {annee} — {reference}", "COM_HETRA", "758", 1, montant, utilisateur);
            Exec(c, t, "update com_imposition set idvente=:vente where id=:id",
                ("vente", facture.IdVente), ("id", imposition));
            return Task.FromResult(facture);
        });

    private static string JournalCaisse(OracleConnection c, OracleTransaction t,
        string type, string compte)
    {
        if (type != "TCA001") return "COMP000075";
        return Scalar(c, t, "select min(id) from compta_journal where compte=:compte",
            ("compte", compte)) ?? "COMP000036";
    }

    private static EncaissementInfo Encaisser(OracleConnection c, OracleTransaction t,
        string sourceId, string? demande, string? imposition, string vente, string personne,
        decimal total, decimal montant, string caisse, string mode, string utilisateur, string token)
    {
        Require(montant > 0 && !string.IsNullOrWhiteSpace(token), "Montant et jeton requis.");
        using (var ancien = Command(c, t,
            "select p.idmvtcaisse,p.montant,p.iddemande,p.idimposition " +
            "from com_paiement p where p.token_operation=:token",
            ("token", token)))
        using (var r = ancien.ExecuteReader())
            if (r.Read())
            {
                Require(r.GetDecimal(1) == montant, "Jeton déjà utilisé pour un autre montant.");
                Require((demande is not null && !r.IsDBNull(2) && r.GetString(2) == demande) ||
                    (imposition is not null && !r.IsDBNull(3) && r.GetString(3) == imposition),
                    "Jeton déjà utilisé pour une autre opération.");
                var paye = Number(c, t, "select montantpaye from vente_cpl where id=:id", ("id", vente));
                return new(r.GetString(0), montant, paye, total - paye);
            }
        decimal reste = Number(c, t, "select montantreste from vente_cpl where id=:id", ("id", vente));
        Require(reste >= montant, "Paiement supérieur au reste dû.");
        string client = Scalar(c, t, "select idclient from com_personne where id=:id",
            ("id", personne)) ?? throw new InvalidOperationException("Client ERP du redevable absent.");
        string? compte, typeCaisse;
        using (var cmd = Command(c, t,
            "select compte,idtypecaisse from caisse where id=:id and etat=11 " +
            "and nvl(actif,1)=1 and compte is not null and id<>'CAIS001' for update",
            ("id", caisse)))
        using (var r = cmd.ExecuteReader())
        {
            Require(r.Read(), "Caisse active introuvable.");
            compte = r.GetString(0); typeCaisse = r.IsDBNull(1) ? null : r.GetString(1);
        }
        Require(Number(c, t, "select count(*) from modepaiement where id=:id", ("id", mode)) == 1,
            "Mode de paiement introuvable.");
        string mvt = IdEpr(c, t, "SEQMOUVEMENTCAISSE", "MTC", true);
        Exec(c, t, "insert into mouvementcaisse(id,designation,idcaisse,idorigine,idtiers,iddevise," +
            "idmodepaiement,daty,datycomptabilisation,debit,credit,taux,etat,heure) " +
            "values(:id,:designation,:caisse,:vente,:client,'AR',:idmode,sysdate,sysdate,0," +
            ":montant,1,11,to_char(systimestamp,'HH24:MI:SS'))",
            ("id", mvt), ("designation", "Paiement communal " + sourceId),
            ("caisse", caisse), ("vente", vente), ("client", client),
            ("idmode", mode), ("montant", montant));
        Exec(c, t, "insert into liaisonpaiement(id,id1,id2,montant,etat,daty) " +
            "values(:id,:mvt,:vente,:montant,11,sysdate)",
            ("id", IdEpr(c, t, "SEQLIAISONPAIEMENT", "LP")),
            ("mvt", mvt), ("vente", vente), ("montant", montant));
        var journal = JournalCaisse(c, t, typeCaisse ?? "", compte!);
        var ecr = CreerEcriture(c, t, mvt, "MTC", "Paiement communal " + sourceId,
            journal, utilisateur);
        SousEcriture(c, t, ecr, compte!, null, montant, 0, journal);
        SousEcriture(c, t, ecr, "411000", client, 0, montant, journal);
        Equilibre(c, t, ecr, montant);
        Exec(c, t, "insert into com_paiement(id,iddemande,idimposition,idmvtcaisse," +
            "date_paiement,montant,token_operation) " +
            "values(:id,:demande,:imposition,:mvt,sysdate,:montant,:token)",
            ("id", Id("PAY")), ("demande", demande), ("imposition", imposition),
            ("mvt", mvt), ("montant", montant), ("token", token));
        decimal payeApres = Number(c, t, "select montantpaye from vente_cpl where id=:id", ("id", vente));
        decimal resteApres = Number(c, t, "select montantreste from vente_cpl where id=:id", ("id", vente));
        Require(payeApres == total - resteApres && resteApres == reste - montant,
            "Paiement ERP ou reste à payer incohérent.");
        if (resteApres == 0)
        {
            var lettre = IdEpr(c, t, "SEQ_COMPTA_LETTRAGE", "LET");
            Exec(c, t, "insert into compta_lettrage(id,lettre,date_lettrage,montant,iduser,etat) " +
                "values(:id,:lettre,sysdate,:montant,:userId,1)",
                ("id", lettre), ("lettre", lettre), ("montant", total), ("userId", utilisateur));
            var nombrePaiements = (int)Number(c, t,
                "select count(*) from liaisonpaiement where id2=:vente and etat=11", ("vente", vente));
            int lignes = Exec(c, t,
                "update compta_sous_ecriture set lettrage=:lettre where compte_aux=:client " +
                "and compte='411000' and lettrage is null and idmere in " +
                "(select id from compta_ecriture where idobjet=:vente or idobjet in " +
                "(select id1 from liaisonpaiement where id2=:vente and etat=11))",
                ("lettre", lettre), ("client", client), ("vente", vente));
            Require(lignes == nombrePaiements + 1, "Lettrage ERP incomplet.");
            if (demande is not null)
                Exec(c, t, "update com_demande_acte set statut='PAYEE' where id=:id", ("id", demande));
            if (imposition is not null)
                Exec(c, t, "update com_imposition set statut='PAYEE' where id=:id", ("id", imposition));
        }
        return new(mvt, montant, payeApres, resteApres);
    }

    public Task<EncaissementInfo> EncaisserDemande(string demande, decimal montant,
        string caisse, string mode, string utilisateur, string token) =>
        _unit.ExecuteAsync((c, t) =>
        {
            string vente, personne, statut; decimal total;
            using (var cmd = Command(c, t,
                "select idvente,iddemandeur,montant,statut from com_demande_acte " +
                "where id=:id for update", ("id", demande)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read() && !r.IsDBNull(0), "Demande non facturée.");
                vente = r.GetString(0); personne = r.GetString(1);
                total = r.GetDecimal(2); statut = r.GetString(3);
            }
            Require(statut is "VALIDEE" or "PAYEE", "Demande non encaissable.");
            return Task.FromResult(Encaisser(c, t, demande, demande, null, vente, personne,
                total, montant, caisse, mode, utilisateur, token));
        });

    public Task<EncaissementInfo> EncaisserImposition(string imposition, decimal montant,
        string caisse, string mode, string utilisateur, string token) =>
        _unit.ExecuteAsync((c, t) =>
        {
            string vente, personne, statut; decimal total;
            using (var cmd = Command(c, t,
                "select idvente,idredevable,montant,statut from com_imposition " +
                "where id=:id for update", ("id", imposition)))
            using (var r = cmd.ExecuteReader())
            {
                Require(r.Read() && !r.IsDBNull(0), "Imposition non facturée.");
                vente = r.GetString(0); personne = r.GetString(1);
                total = r.GetDecimal(2); statut = r.GetString(3);
            }
            Require(statut is "DUE" or "PAYEE", "Imposition non encaissable.");
            return Task.FromResult(Encaisser(c, t, imposition, null, imposition, vente, personne,
                total, montant, caisse, mode, utilisateur, token));
        });

    public Task Delivrer(string demande) => _unit.ExecuteAsync((c, t) =>
    {
        using var cmd = Command(c, t,
            "select statut,montant from com_demande_acte where id=:id for update", ("id", demande));
        using var r = cmd.ExecuteReader();
        Require(r.Read(), "Demande introuvable.");
        var statut = r.GetString(0); var montant = r.GetDecimal(1);
        Require(statut == "PAYEE" || (montant == 0 && statut == "VALIDEE"),
            "La demande doit être validée et réglée avant délivrance.");
        Exec(c, t, "update com_demande_acte set statut='DELIVREE',date_delivrance=sysdate where id=:id",
            ("id", demande));
        return Task.FromResult(true);
    });
}
