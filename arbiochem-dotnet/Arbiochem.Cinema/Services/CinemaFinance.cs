using Arbiochem.Cinema.Models;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Cinema.Services;

/// <summary>Vente des seuls billets cinéma dans les tables ERP existantes.</summary>
public sealed partial class CinemaService
{
    public sealed record AchatResultat(string IdAchat, string IdVente, string IdMvtCaisse,
        decimal Montant, decimal Paye, decimal Reste);

    private sealed record BilletAVendre(string Id, string Code, string IdRangee, string Rangee,
        int Numero, decimal Prix, string? IdBillet, string? IdReservation);

    private IReadOnlyList<Choix> ChoixSql(string sql)
    {
        using var c = Ouvrir();
        using var cmd = Command(c, null, sql);
        using var r = cmd.ExecuteReader();
        var resultat = new List<Choix>();
        while (r.Read()) resultat.Add(new(r.GetString(0), r.GetString(1)));
        return resultat;
    }

    public IReadOnlyList<Choix> ListerClients() => ChoixSql(
        "select id,nvl(nom,id) from client where nvl(estactif,1)<>0 order by nom,id");
    public IReadOnlyList<Choix> ListerCaisses() => ChoixSql(
        "select id,nvl(val,id) from caisse where etat=11 and nvl(actif,1)=1 " +
        "and compte is not null and id<>'CAIS001' order by val,id");
    public IReadOnlyList<Choix> ListerModesPaiement() => ChoixSql(
        "select id,nvl(val,id) from modepaiement order by val,id");

    private static string IdentifiantEpr(OracleConnection c, OracleTransaction t,
        string sequence, string prefix, bool horodate = false)
    {
        using var cmd = Command(c, t, $"select {sequence}.nextval from dual");
        var n = Convert.ToInt64(cmd.ExecuteScalar());
        return prefix + n.ToString("D6") + (horodate ? DateTime.Now.ToString("HHmmss") : "");
    }

    private static decimal ScalaireDecimal(OracleConnection c, OracleTransaction t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        return Convert.ToDecimal(cmd.ExecuteScalar() ?? 0m);
    }

    private static int Executer(OracleConnection c, OracleTransaction t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        return cmd.ExecuteNonQuery();
    }

    private static string Texte(OracleConnection c, OracleTransaction t, string sql,
        params (string Name, object? Value)[] args)
    {
        using var cmd = Command(c, t, sql, args);
        return cmd.ExecuteScalar() as string ?? throw new InvalidOperationException("Référence ERP introuvable.");
    }

    public AchatResultat Acheter(string idSeance, string idClient, IReadOnlyCollection<string> idsPlaces,
        string idCaisse, string idModePaiement, string utilisateur, string token) =>
        AcheterInterne(idSeance, idClient, idsPlaces, null, idCaisse, idModePaiement, utilisateur, token);

    public AchatResultat AcheterReservation(string idReservation, string idCaisse,
        string idModePaiement, string utilisateur, string token)
    {
        if (string.IsNullOrWhiteSpace(idReservation)) throw new ArgumentException("Réservation obligatoire.");
        using var c = Ouvrir();
        using var cmd = Command(c, null,
            "select r.idseance,r.idclient,b.idplace from cinema_reservation r " +
            "join cinema_billet b on b.idreservation=r.id and b.statut='RESERVEE' " +
            "where r.id=:id and r.statut='ACTIVE' order by b.idplace", ("id", idReservation));
        using var rd = cmd.ExecuteReader();
        string? seance = null, client = null;
        var places = new List<string>();
        while (rd.Read()) { seance = rd.GetString(0); client = rd.GetString(1); places.Add(rd.GetString(2)); }
        if (seance is null || client is null || places.Count == 0)
            throw new InvalidOperationException("Cette réservation n'a plus de places à acheter.");
        return AcheterInterne(seance, client, places, idReservation,
            idCaisse, idModePaiement, utilisateur, token);
    }

    private AchatResultat AcheterInterne(string idSeance, string idClient,
        IReadOnlyCollection<string> idsPlaces, string? idReservation, string idCaisse,
        string idModePaiement, string utilisateur, string token)
    {
        var ids = idsPlaces.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim())
            .Distinct(StringComparer.Ordinal).OrderBy(x => x, StringComparer.Ordinal).ToArray();
        if (string.IsNullOrWhiteSpace(idSeance) || string.IsNullOrWhiteSpace(idClient)
            || string.IsNullOrWhiteSpace(idCaisse) || string.IsNullOrWhiteSpace(idModePaiement)
            || string.IsNullOrWhiteSpace(token) || ids.Length is < 1 or > 50)
            throw new ArgumentException("Séance, client, places, caisse, mode et jeton obligatoires (50 places maximum).");
        using var c = Ouvrir();
        using var t = c.BeginTransaction();
        try
        {
            var deja = AchatParToken(c, t, token);
            if (deja is not null) { t.Rollback(); return deja; }

            string film, salle, titre;
            DateTime debut;
            using (var cmd = Command(c, t,
                "select s.idfilm,s.idsalle,s.date_debut,f.titre from cinema_seance s " +
                "join cinema_film f on f.id=s.idfilm where s.id=:id and s.statut='PROGRAMMEE' " +
                "and s.etat=1 for update of s.id", ("id", idSeance)))
            using (var rd = cmd.ExecuteReader())
            {
                if (!rd.Read()) throw new InvalidOperationException("Séance non programmée.");
                film = rd.GetString(0); salle = rd.GetString(1);
                debut = rd.GetDateTime(2); titre = rd.GetString(3);
            }
            // Sérialise aussi la numérotation et la configuration de cette salle.
            _ = Texte(c, t, "select id from cinema_salle where id=:id and etat=1 for update", ("id", salle));
            _ = Texte(c, t, "select id from client where id=:id and nvl(estactif,1)<>0", ("id", idClient));
            string compteClient = Texte(c, t, "select compte from client where id=:id", ("id", idClient));
            if (string.IsNullOrWhiteSpace(compteClient)) throw new InvalidOperationException("Compte client absent.");
            string compteCaisse, typeCaisse;
            using (var cmd = Command(c, t,
                "select compte,idtypecaisse from caisse where id=:id and etat=11 " +
                "and nvl(actif,1)=1 and compte is not null and id<>'CAIS001' for update", ("id", idCaisse)))
            using (var rd = cmd.ExecuteReader())
            {
                if (!rd.Read()) throw new InvalidOperationException("Caisse active introuvable.");
                compteCaisse = rd.GetString(0); typeCaisse = rd.IsDBNull(1) ? "" : rd.GetString(1);
            }
            _ = Texte(c, t, "select id from modepaiement where id=:id", ("id", idModePaiement));

            if (idReservation is not null)
            {
                using var cmd = Command(c, t,
                    "select id from cinema_reservation where id=:id and idseance=:seance " +
                    "and idclient=:client and statut='ACTIVE' for update",
                    ("id", idReservation), ("seance", idSeance), ("client", idClient));
                if (cmd.ExecuteScalar() is null)
                    throw new InvalidOperationException("La réservation a changé ou appartient à un autre client.");
                var nombre = ScalaireDecimal(c, t,
                    "select count(*) from cinema_billet where idreservation=:id and statut='RESERVEE'",
                    ("id", idReservation));
                if (nombre != ids.Length) throw new InvalidOperationException("Les places de la réservation ont changé.");
            }

            var billets = new List<BilletAVendre>();
            var tarifables = new List<PlaceTarifee>();
            foreach (var idPlace in ids)
            {
                string code, idRangee, rangee; int numero;
                using (var cmd = Command(c, t,
                    "select p.code,r.id,r.code,p.numero from cinema_place p " +
                    "join cinema_rangee r on r.id=p.idrangee where p.id=:id and p.etat=1 " +
                    "and r.etat=1 and r.idsalle=:salle for update of p.id",
                    ("id", idPlace), ("salle", salle)))
                using (var rd = cmd.ExecuteReader())
                {
                    if (!rd.Read()) throw new InvalidOperationException("Place inactive ou étrangère à la salle.");
                    code = rd.GetString(0); idRangee = rd.GetString(1);
                    rangee = rd.GetString(2); numero = rd.GetInt32(3);
                }
                string? statut = null, idBillet = null, reservationBillet = null;
                decimal? prixFige = null;
                using (var cmd = Command(c, t,
                    "select statut,id,idreservation,prix_applique from cinema_billet " +
                    "where idseance=:seance and idplace=:place and statut in ('RESERVEE','VENDUE') for update",
                    ("seance", idSeance), ("place", idPlace)))
                using (var rd = cmd.ExecuteReader())
                {
                    if (rd.Read())
                    {
                        statut = rd.GetString(0); idBillet = rd.GetString(1);
                        reservationBillet = rd.IsDBNull(2) ? null : rd.GetString(2);
                        prixFige = rd.GetDecimal(3);
                    }
                }
                if (idReservation is null && statut is not null)
                    throw new InvalidOperationException($"La place {code} n'est plus disponible.");
                if (idReservation is not null && (statut != "RESERVEE" || reservationBillet != idReservation))
                    throw new InvalidOperationException($"La place {code} ne fait plus partie de cette réservation.");
                decimal prix;
                if (idReservation is not null) prix = prixFige!.Value;
                else
                {
                    prix = ScalaireDecimal(c, t,
                        "select prix from cinema_tarif_date where idfilm=:film and idrangee=:rangee " +
                        "and date_effet=(select max(date_effet) from cinema_tarif_date " +
                        "where idfilm=:film and idrangee=:rangee and date_effet<=:debut)",
                        ("film", film), ("rangee", idRangee), ("debut", debut));
                    // Un tarif zéro est valide, mais une version manquante ne l'est pas.
                    using var existe = Command(c, t,
                        "select count(*) from cinema_tarif_date where idfilm=:film and idrangee=:rangee " +
                        "and date_effet<=:debut", ("film", film), ("rangee", idRangee), ("debut", debut));
                    if (Convert.ToInt32(existe.ExecuteScalar()) == 0)
                        throw new InvalidOperationException($"Tarif absent pour la rangée {rangee}.");
                    tarifables.Add(new(idPlace, idRangee, numero, prix));
                }
                billets.Add(new(idPlace, code, idRangee, rangee, numero, prix, idBillet, reservationBillet));
            }
            if (idReservation is null)
            {
                var remises = new List<RemiseCinema>();
                using var cmd = Command(c, t,
                    "select categorie_reservee,nombre_place,categorie_remise,nombre_place_remise,valeur,id " +
                    "from cinema_remise where idsalle=:salle order by id", ("salle", salle));
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) remises.Add(new(salle, rd.GetString(0), rd.GetInt32(1),
                    rd.GetString(2), rd.GetInt32(3), rd.GetDecimal(4), rd.GetString(5)));
                CinemaPricing.AppliquerRemises(tarifables, remises);
                billets = billets.Select(b => b with
                { Prix = tarifables.First(p => p.Id == b.Id).PrixApplique }).ToList();
            }
            decimal total = billets.Sum(x => x.Prix);
            if (total <= 0) throw new InvalidOperationException("Le total doit être positif pour un encaissement immédiat.");
            string achat = ProchainId(c, t, "SEQ_CINEMA_ACHAT", "CACH");
            Executer(c, t, "insert into cinema_achat(id,idseance,idclient,date_achat,montant,statut," +
                "token_operation,cree_par) values(:id,:seance,:client,systimestamp,:montant,'EN_COURS',:token,:userId)",
                ("id", achat), ("seance", idSeance), ("client", idClient), ("montant", total),
                ("token", token), ("userId", utilisateur));

            var (vente, details) = CreerFactureCinema(c, t, achat, idClient, titre, billets, total, utilisateur);
            foreach (var b in billets)
            {
                var idDetail = details[b.IdRangee];
                if (idReservation is not null)
                {
                    if (Executer(c, t, "update cinema_billet set statut='VENDUE',idachat=:achat,idventedetail=:detail " +
                        "where id=:id and statut='RESERVEE' and idreservation=:reservation",
                        ("achat", achat), ("detail", idDetail), ("id", b.IdBillet),
                        ("reservation", idReservation)) != 1)
                        throw new InvalidOperationException("Billet réservé modifié pendant l'achat.");
                }
                else Executer(c, t,
                    "insert into cinema_billet(id,idachat,idseance,idplace,prix_applique,statut,idventedetail,date_creation) " +
                    "values(:id,:achat,:seance,:place,:prix,'VENDUE',:detail,systimestamp)",
                    ("id", ProchainId(c, t, "SEQ_CINEMA_BILLET", "BIL")), ("achat", achat),
                    ("seance", idSeance), ("place", b.Id), ("prix", b.Prix), ("detail", idDetail));
            }
            if (idReservation is not null)
                Executer(c, t, "update cinema_reservation set statut='CONVERTIE' where id=:id and statut='ACTIVE'",
                    ("id", idReservation));
            Executer(c, t, "update cinema_achat set idvente=:vente,statut='FACTUREE' where id=:id",
                ("vente", vente), ("id", achat));
            string mouvement = EncaisserCinema(c, t, achat, vente, idClient, idCaisse,
                idModePaiement, compteClient, compteCaisse, typeCaisse, total, utilisateur, token);
            var reste = ScalaireDecimal(c, t, "select montantreste from vente_cpl where id=:id", ("id", vente));
            var paye = ScalaireDecimal(c, t, "select montantpaye from vente_cpl where id=:id", ("id", vente));
            if (reste != 0 || paye != total)
                throw new InvalidOperationException("Facture non intégralement réglée : transaction annulée.");
            t.Commit();
            return new(achat, vente, mouvement, total, paye, reste);
        }
        catch (OracleException ex) when (ex.Number == 1)
        { t.Rollback(); throw new InvalidOperationException("Place ou opération déjà attribuée. Rechargez le plan.", ex); }
        catch { t.Rollback(); throw; }
    }

    private static AchatResultat? AchatParToken(OracleConnection c, OracleTransaction t, string token)
    {
        using var cmd = Command(c, t,
            "select a.id,a.idvente,a.montant,nvl(v.montantpaye,0),nvl(v.montantreste,a.montant)," +
            "(select max(p.idmvtcaisse) from cinema_paiement p where p.idachat=a.id) " +
            "from cinema_achat a left join vente_cpl v on v.id=a.idvente where a.token_operation=:token",
            ("token", token));
        using var rd = cmd.ExecuteReader();
        if (!rd.Read()) return null;
        if (rd.IsDBNull(1) || rd.IsDBNull(5))
            throw new InvalidOperationException("Opération précédente incomplète, contactez l'administrateur.");
        return new(rd.GetString(0), rd.GetString(1), rd.GetString(5),
            rd.GetDecimal(2), rd.GetDecimal(3), rd.GetDecimal(4));
    }

    private static (string Vente, Dictionary<string, string> Details) CreerFactureCinema(
        OracleConnection c, OracleTransaction t, string achat, string client, string film,
        IReadOnlyList<BilletAVendre> billets, decimal total, string utilisateur)
    {
        string vente = IdentifiantEpr(c, t, "SEQVENTE", "VNT", true);
        string designation = "Billets cinéma - " + film;
        if (designation.Length > 255) designation = designation[..255];
        Executer(c, t,
            "insert into vente(id,designation,idmagasin,daty,datyprevu,idclient,idorigine,remarque," +
            "estprevu,fraislivraison,modepaiement,etat,numerofacture) " +
            "values(:id,:designation,'PNTVNT001',sysdate,sysdate,:client,:achat," +
            "'Facture automatique du module cinéma',2,0,'CREDIT',11,:numero)",
            ("id", vente), ("designation", designation), ("client", client), ("achat", achat),
            ("numero", "CIN-" + achat));
        var details = new Dictionary<string, string>();
        foreach (var groupe in billets.GroupBy(x => x.IdRangee))
        {
            string id = IdentifiantEpr(c, t, "SEQVENTEDETAILS", "VTD", true);
            var premier = groupe.First();
            decimal montant = groupe.Sum(x => x.Prix);
            string libelle = $"Lot de {groupe.Count()} billets {film} - places {string.Join(", ", groupe.Select(x => x.Code))}";
            if (libelle.Length > 250) libelle = libelle[..250];
            string produit = "CINEMA_BILLET_" + premier.Rangee;
            _ = Texte(c, t,
                "select id from as_ingredients where id=:id and nvl(actif,1)=1 and isvente=1",
                ("id", produit));
            Executer(c, t,
                "insert into vente_details(id,idvente,idproduit,idorigine,qte,iddevise,tauxdechange," +
                "designation,compte,unite,poids,ristourne,pu,remise,tva,puachat,puvente,purevient," +
                "montant,remisearbiochem,ristournearbiochem) " +
                "values(:id,:vente,:produit,:rangee,1,'AR',1,:libelle,'706','UNT00005',0,0," +
                ":montant,0,0,0,:montant,0,:montant,0,0)",
                ("id", id), ("vente", vente), ("produit", produit),
                ("rangee", groupe.Key), ("libelle", libelle), ("montant", montant));
            details.Add(groupe.Key, id);
        }
        var montantFacture = ScalaireDecimal(c, t,
            "select montant from vente_cpl where id=:id", ("id", vente));
        if (montantFacture != total)
            throw new InvalidOperationException($"Facture incohérente : {montantFacture} au lieu de {total} Ar.");
        string ecr = CreerEcriture(c, t, vente, "VNT", designation, "COMP000039", utilisateur);
        foreach (var groupe in billets.GroupBy(x => x.IdRangee))
            CreerSousEcriture(c, t, ecr, "706", null, 0, groupe.Sum(x => x.Prix), "COMP000039");
        CreerSousEcriture(c, t, ecr, Texte(c, t, "select compte from client where id=:id", ("id", client)),
            client, total, 0, "COMP000039");
        VerifierEquilibre(c, t, ecr, total);
        return (vente, details);
    }

    private static string EncaisserCinema(OracleConnection c, OracleTransaction t, string achat,
        string vente, string client, string caisse, string mode, string compteClient,
        string compteCaisse, string typeCaisse, decimal montant, string utilisateur, string token)
    {
        var resteAvant = ScalaireDecimal(c, t,
            "select montantreste from vente_cpl where id=:id", ("id", vente));
        if (resteAvant != montant) throw new InvalidOperationException("Reste à payer incohérent avant encaissement.");
        string mvt = IdentifiantEpr(c, t, "SEQMOUVEMENTCAISSE", "MTC", true);
        Executer(c, t,
            "insert into mouvementcaisse(id,designation,idcaisse,idorigine,idtiers,iddevise," +
            "idmodepaiement,daty,datycomptabilisation,debit,credit,taux,etat,heure) " +
            "values(:id,:designation,:caisse,:vente,:client,'AR',:paiementMode,sysdate,sysdate,0,:montant,1,11," +
            "to_char(systimestamp,'HH24:MI:SS'))",
            ("id", mvt), ("designation", "Paiement billets cinéma " + achat),
            ("caisse", caisse), ("vente", vente), ("client", client), ("paiementMode", mode),
            ("montant", montant));
        Executer(c, t,
            "insert into liaisonpaiement(id,id1,id2,montant,etat,daty) " +
            "values(:id,:mvt,:vente,:montant,11,sysdate)",
            ("id", IdentifiantEpr(c, t, "SEQLIAISONPAIEMENT", "LP")),
            ("mvt", mvt), ("vente", vente), ("montant", montant));
        string journal = typeCaisse == "TCA001" ?
            TexteJournalBanque(c, t, compteCaisse) : "COMP000075";
        string ecr = CreerEcriture(c, t, mvt, "MTC", "Paiement billets cinéma " + achat,
            journal, utilisateur);
        CreerSousEcriture(c, t, ecr, compteCaisse, null, montant, 0, journal);
        CreerSousEcriture(c, t, ecr, compteClient, client, 0, montant, journal);
        VerifierEquilibre(c, t, ecr, montant);
        string lettre = IdentifiantEpr(c, t, "SEQ_COMPTA_LETTRAGE", "LET");
        // Le code de lettrage est propre au couple facture/encaissement cinéma.
        Executer(c, t, "insert into compta_lettrage(id,lettre,date_lettrage,montant,iduser,etat) " +
            "values(:id,:lettre,sysdate,:montant,:utilisateur,1)",
            ("id", lettre), ("lettre", lettre), ("montant", montant), ("utilisateur", utilisateur));
        int lignes = Executer(c, t,
            "update compta_sous_ecriture set lettrage=:lettrage where idmere in " +
            "(select id from compta_ecriture where idobjet in (:vente,:mvt)) " +
            "and compte_aux=:client and compte=:compte and lettrage is null",
            ("lettrage", lettre), ("vente", vente), ("mvt", mvt),
            ("client", client), ("compte", compteClient));
        if (lignes != 2) throw new InvalidOperationException("Lettrage client incomplet.");
        Executer(c, t,
            "insert into cinema_paiement(id,idachat,idmvtcaisse,montant,token_operation,date_paiement) " +
            "values(:id,:achat,:mvt,:montant,:token,systimestamp)",
            ("id", ProchainId(c, t, "SEQ_CINEMA_PAY", "CPAY")), ("achat", achat),
            ("mvt", mvt), ("montant", montant), ("token", token));
        if (ScalaireDecimal(c, t,
            "select count(*) from liaisonpaiement where id1=:mvt and id2=:vente and montant=:montant and etat=11",
            ("mvt", mvt), ("vente", vente), ("montant", montant)) != 1)
            throw new InvalidOperationException("Liaison de paiement unique absente.");
        return mvt;
    }

    private static string TexteJournalBanque(OracleConnection c, OracleTransaction t, string compte)
    {
        using var cmd = Command(c, t,
            "select min(id) from compta_journal where compte=:compte", ("compte", compte));
        return cmd.ExecuteScalar() as string ?? "COMP000036";
    }

    private static string CreerEcriture(OracleConnection c, OracleTransaction t, string objet,
        string origine, string designation, string journal, string utilisateur)
    {
        string id = IdentifiantEpr(c, t, "SEQ_COMPTA_ECRITURE", "ECR");
        Executer(c, t,
            "insert into compta_ecriture(id,daty,datecomptable,exercice,designation,etat," +
            "journal,origine,idobjet,iduser) values(:id,sysdate,sysdate,:exercice,:designation,1," +
            ":journal,:origine,:objet,:utilisateur)",
            ("id", id), ("exercice", DateTime.Today.Year), ("designation", designation),
            ("journal", journal), ("origine", origine), ("objet", objet), ("utilisateur", utilisateur));
        return id;
    }

    private static void CreerSousEcriture(OracleConnection c, OracleTransaction t, string ecriture,
        string compte, string? compteAux, decimal debit, decimal credit, string journal)
    {
        Executer(c, t,
            "insert into compta_sous_ecriture(id,idmere,compte,compte_aux,debit,credit,etat," +
            "journal,exercice,daty) values(:id,:mere,:compte,:aux,:debit,:credit,1,:journal,:exercice,sysdate)",
            ("id", IdentifiantEpr(c, t, "SEQ_COMPTA_SOUS_ECRITURE", "SECR")),
            ("mere", ecriture), ("compte", compte), ("aux", compteAux),
            ("debit", debit), ("credit", credit), ("journal", journal),
            ("exercice", DateTime.Today.Year));
    }

    private static void VerifierEquilibre(OracleConnection c, OracleTransaction t, string ecriture, decimal montant)
    {
        using var cmd = Command(c, t,
            "select nvl(sum(debit),0),nvl(sum(credit),0) from compta_sous_ecriture where idmere=:id",
            ("id", ecriture));
        using var rd = cmd.ExecuteReader(); rd.Read();
        if (rd.GetDecimal(0) != montant || rd.GetDecimal(1) != montant)
            throw new InvalidOperationException("Écriture comptable déséquilibrée.");
    }
}
