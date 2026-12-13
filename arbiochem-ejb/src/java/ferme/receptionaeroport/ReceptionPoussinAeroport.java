package ferme.receptionaeroport;

import java.sql.Connection;
import bean.ClassMere;
import java.sql.Date;
import bean.ClassMAPTable;
import ferme.utils.PoussinWorkflowUtil;
import utilitaire.UtilDB;

/**
 *
 * @author Safidy
 */
public class ReceptionPoussinAeroport extends ClassMere {
    private String id, idLot, remarque, heureDepart, heureArrive, idCommandePoussin;
    private Date daty;
    private double qteRecus, qteTheorique, qteMorte;
    private int nbrCartonMale, nbrCartonFemelle, etat;

    public ReceptionPoussinAeroport() throws Exception {
        super.setNomTable("receptionPoussinAeroport");
        this.setNomClasseFille("ferme.receptionaeroport.ReceptionPoussinAeroportDetail");
        this.setLiaisonFille("idMere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("RPA", "GETSEQRECEPTIONPOUSSINAEROPORT");
        this.setId(this.makePK(c));
    }

    @Override
    public String getTuppleID() {
        return id;
    }

    public int getNbrCartonMale() {
        return nbrCartonMale;
    }

    public int getEtat() {
        return etat;
    }

    public void setEtat(int etat) {
        this.etat = etat;
    }

    public void setNbrCartonMale(int nbrCartonMale) {
        this.nbrCartonMale = nbrCartonMale;
    }

    public int getNbrCartonFemelle() {
        return nbrCartonFemelle;
    }

    public void setNbrCartonFemelle(int nbrCartonFemelle) {
        this.nbrCartonFemelle = nbrCartonFemelle;
    }

    @Override
    public String getAttributIDName() {
        return "id";
    }

    @Override
    public String getNomClasseFille() {
        return "ferme.receptionaeroport.ReceptionPoussinAeroportDetail";
    }

    @Override
    public String getLiaisonFille() {
        return "idMere";
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public String getIdLot() {
        return idLot;
    }

    public void setIdLot(String idLot) {
        this.idLot = idLot;
    }

    public String getRemarque() {
        return remarque;
    }

    public void setRemarque(String remarque) {
        this.remarque = remarque;
    }

    public Date getDaty() {
        return daty;
    }

    public void setDaty(Date daty) {
        this.daty = daty;
    }

    public double getQteRecus() {
        return qteRecus;
    }

    public void setQteRecus(double qteRecus) {
        this.qteRecus = qteRecus;
    }

    public String getHeureDepart() {
        return heureDepart;
    }

    public void setHeureDepart(String heureDepart) {
        this.heureDepart = heureDepart;
    }

    public String getHeureArrive() {
        return heureArrive;
    }

    public void setHeureArrive(String heureArrive) {
        this.heureArrive = heureArrive;
    }

    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        boolean fermer = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            fermer = true;
        }
        try {
            verifierMetier(c, false);
            return super.createObject(u, c);
        } finally {
            if (fermer)
                c.close();
        }
    }

    @Override
    public int updateObject(String u, Connection c) throws Exception {
        boolean fermer = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            fermer = true;
        }
        try {
            verifierMetier(c, true);
            return super.updateObject(u, c);
        } finally {
            if (fermer)
                c.close();
        }
    }

    @Override
    public Object validerObject(String u, Connection c) throws Exception {
        boolean fermer = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            fermer = true;
        }
        try {
            String commande = PoussinWorkflowUtil.texte(c,
                    "select idcommandepoussin from receptionpoussinaeroport where id=?", getId());
            PoussinWorkflowUtil.exigerDateApres(c,
                    PoussinWorkflowUtil.date(c, "select daty from receptionpoussinaeroport where id=?", getId()),
                    "select daty from commandepoussin where id=?", commande,
                    "r\u00e9ception a\u00e9roport", "commande");
            double ok = PoussinWorkflowUtil.nombre(c,
                    "select count(*) from receptionpoussinaeroport r join commandepoussin cp on cp.id=r.idcommandepoussin "
                            +
                            "where r.id=? and cp.etat=11 and r.qterecus>=0 and r.qterecus<=cp.qtecommande",
                    getId());
            if (ok == 0)
                throw new Exception("R\u00e9ception incoh\u00e9rente ou commande non valid\u00e9e");
            return super.validerObject(u, c);
        } finally {
            if (fermer)
                c.close();
        }
    }

    private void verifierMetier(Connection c, boolean modification) throws Exception {
        if (daty == null)
            throw new Exception("La date de r\u00e9ception est obligatoire");
        PoussinWorkflowUtil.exigerValide(c, "COMMANDEPOUSSIN", idCommandePoussin, "La commande poussin");
        PoussinWorkflowUtil.exigerDateApres(c, daty, "select daty from commandepoussin where id=?",
                idCommandePoussin, "r\u00e9ception a\u00e9roport", "commande");
        double theorique = PoussinWorkflowUtil.nombre(c, "select qtecommande from commandepoussin where id=?",
                idCommandePoussin);
        String lotCommande = PoussinWorkflowUtil.texte(c, "select idlot from commandepoussin where id=?",
                idCommandePoussin);
        if (qteRecus < 0)
            throw new Exception("La quantit\u00e9 re\u00e7ue ne peut pas \u00eatre n\u00e9gative");
        if (qteMorte < 0)
            throw new Exception("Le nombre de morts \u00e0 l'a\u00e9roport ne peut pas \u00eatre n\u00e9gatif");
        if (qteMorte > qteRecus)
            throw new Exception("Le nombre de morts \u00e0 l'a\u00e9roport ne peut pas d\u00e9passer la quantit\u00e9 re\u00e7ue");
        double deja = modification
                ? PoussinWorkflowUtil.nombre(c,
                        "select nvl(sum(qterecus),0) from receptionpoussinaeroport where idcommandepoussin=? and id<>?",
                        idCommandePoussin, id)
                : PoussinWorkflowUtil.nombre(c,
                        "select nvl(sum(qterecus),0) from receptionpoussinaeroport where idcommandepoussin=?",
                        idCommandePoussin);
        if (deja + qteRecus > theorique)
            throw new Exception(
                    "La quantit\u00e9 re\u00e7ue d\u00e9passe le restant de la commande (" + (theorique - deja) + ")");
        setQteTheorique(theorique);
        setIdLot(lotCommande);
    }

    public void checkQteFille() throws Exception {
        ReceptionPoussinAeroportDetail[] fille = (ReceptionPoussinAeroportDetail[]) this.getFille();
        double qteFille = 0;
        for (ReceptionPoussinAeroportDetail f : fille) {
            qteFille += f.getQte();
        }
        if (this.getQteRecus() != qteFille)
            throw new Exception("La quantit\u00e9 totale en d\u00e9tails : (" + qteFille
                    + ") est diff\u00e9rente de la quantit\u00e9 re\u00e7ue : (" + this.getQteRecus() + ")");
    }

    public String getIdCommandePoussin() {
        return idCommandePoussin;
    }

    public void setIdCommandePoussin(String v) {
        idCommandePoussin = v;
    }

    public double getQteTheorique() {
        return qteTheorique;
    }

    public void setQteTheorique(double v) {
        qteTheorique = v;
    }

    public double getQteMorte() {
        return qteMorte;
    }

    public void setQteMorte(double v) {
        qteMorte = v;
    }
}
