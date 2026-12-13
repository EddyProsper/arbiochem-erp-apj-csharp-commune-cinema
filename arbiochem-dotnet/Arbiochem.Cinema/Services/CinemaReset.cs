using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Cinema.Services;

public sealed partial class CinemaService
{
    /// <summary>Supprime uniquement les opérations cinéma et leurs écritures propres, jamais les référentiels.</summary>
    public string ReinitialiserDonneesTestCinema()
    {
        using var c = Ouvrir();
        using var t = c.BeginTransaction();
        try
        {
            using (var identite = Command(c, t,
                "select user,sys_context('USERENV','SERVICE_NAME') from dual"))
            using (var r = identite.ExecuteReader())
            {
                r.Read();
                if (!string.Equals(r.GetString(0), "ARBIOCHEMSTANDARD", StringComparison.OrdinalIgnoreCase)
                    || !string.Equals(r.GetString(1), "xepdb1", StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException("Réinitialisation réservée à ARBIOCHEMSTANDARD/xepdb1.");
            }
            using (var cmd = Command(c, t, "select id from cinema_seance for update"))
            using (var r = cmd.ExecuteReader()) while (r.Read()) { }
            const string ventes = "(select idvente from cinema_achat where idvente is not null)";
            const string paiements = "(select idmvtcaisse from cinema_paiement)";
            const string mouvements = "(select id from mouvementcaisse where idorigine in " + ventes + ")";
            const string ecritures = "(select id from compta_ecriture where idobjet in " + ventes +
                " or idobjet in " + mouvements + ")";
            const string lettrages = "(select distinct lettrage from compta_sous_ecriture " +
                "where idmere in " + ecritures + " and lettrage is not null)";
            if (ScalaireDecimal(c, t, "select count(*) from mouvementcaisse where idorigine in " + ventes +
                    " and id not in " + paiements) > 0
                || ScalaireDecimal(c, t, "select count(*) from liaisonpaiement where id2 in " + ventes +
                    " and id1 not in " + paiements) > 0
                || ScalaireDecimal(c, t, "select count(*) from liaisonpaiement where id1 in " + paiements +
                    " and id2 not in " + ventes) > 0)
                throw new InvalidOperationException("Un paiement externe concerne une facture cinéma : suppression refusée.");
            if (ScalaireDecimal(c, t, "select count(*) from compta_sous_ecriture where lettrage in " +
                    lettrages + " and idmere not in " + ecritures) > 0)
                throw new InvalidOperationException("Lettrage partagé avec une autre opération : suppression refusée.");
            int reservations = (int)ScalaireDecimal(c, t, "select count(*) from cinema_reservation");
            int factures = (int)ScalaireDecimal(c, t,
                "select count(*) from cinema_achat where idvente is not null");
            Executer(c, t, "delete from liaisonpaiement where id2 in " + ventes);
            Executer(c, t, "delete from mvtcaisseprevision where id1 in " + mouvements);
            Executer(c, t, "delete from compta_lettrage where id in " + lettrages);
            Executer(c, t, "delete from compta_sous_ecriture where idmere in " + ecritures);
            Executer(c, t, "delete from compta_ecriture where id in " + ecritures);
            Executer(c, t, "delete from cinema_paiement");
            Executer(c, t, "delete from cinema_billet");
            Executer(c, t, "delete from cinema_reservation");
            Executer(c, t, "delete from mouvementcaisse where id in " + mouvements);
            Executer(c, t, "delete from vente_details where idvente in " + ventes);
            Executer(c, t, "delete from cinema_achat");
            Executer(c, t, "delete from vente where id in " + ventes);
            t.Commit();
            return $"Cinéma réinitialisé : {reservations} réservation(s), {factures} facture(s) supprimées. Films, salles, tarifs et séances conservés.";
        }
        catch { t.Rollback(); throw; }
    }
}
