package ferme.receptionsite;

import bean.ClassMAPTable;
import bean.ClassMere;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;
import java.sql.Date;
import utilitaire.UtilDB;

public class ReceptionPoussinSite extends ClassMere {
    private String id, idReceptionAeroport, idLot, remarque;
    private Date daty;
    private int etat;

    public ReceptionPoussinSite() 
    throws Exception {
        setNomTable("RECEPTIONPOUSSINSITE");
        setNomClasseFille("ferme.receptionsite.ReceptionPoussinSiteDetail");
        setLiaisonFille("idMere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("RPS", "GETSEQRECEPTIONPOUSSINSITE");
        setId(makePK(c));
    }

    @Override
    public String getTuppleID() {
        return id;
    }

    @Override
    public String getAttributIDName() {
        return "id";
    }

    @Override
    public String getNomClasseFille() {
        return "ferme.receptionsite.ReceptionPoussinSiteDetail";
    }

    @Override
    public String getLiaisonFille() {
        return "idMere";
    }

    private void verifier(Connection c, boolean modification) throws Exception {
        if (daty == null)
            throw new Exception("La date de r\u00e9ception site est obligatoire");
        PoussinWorkflowUtil.exigerValide(c, "RECEPTIONPOUSSINAEROPORT", idReceptionAeroport,
                "La r\u00e9ception a\u00e9roport");
        PoussinWorkflowUtil.exigerDateApres(c, daty, "select daty from receptionpoussinaeroport where id=?",
                idReceptionAeroport, "r\u00e9ception site", "r\u00e9ception a\u00e9roport");
        String lot = PoussinWorkflowUtil.texte(c, "select idlot from receptionpoussinaeroport where id=?",
                idReceptionAeroport);
        double recu = PoussinWorkflowUtil.nombre(c, "select qterecus from receptionpoussinaeroport where id=?",
                idReceptionAeroport);
        double autre = modification
                ? PoussinWorkflowUtil.nombre(c,
                        "select count(*) from receptionpoussinsite where idreceptionaeroport=? and id<>?",
                        idReceptionAeroport, id)
                : PoussinWorkflowUtil.nombre(c, "select count(*) from receptionpoussinsite where idreceptionaeroport=?",
                        idReceptionAeroport);
        if (autre > 0)
            throw new Exception("Cette r\u00e9ception a\u00e9roport a d\u00e9j\u00e0 une r\u00e9ception site");
        ReceptionPoussinSiteDetail[] details = (ReceptionPoussinSiteDetail[]) getFille();
        if (details == null || details.length == 0)
            throw new Exception("Au moins une ligne de sant\u00e9 est obligatoire");
        double somme = 0;
        for (int i = 0; i < details.length; i++) {
            details[i].verifierValeurs();
            somme += details[i].getQte();
        }
        if (Math.abs(somme - recu) > 0.0001)
            throw new Exception("La somme des quantit\u00e9s site (" + somme
                    + ") doit \u00eatre \u00e9gale \u00e0 la quantit\u00e9 re\u00e7ue \u00e0 l'a\u00e9roport (" + recu
                    + ")");
        setIdLot(lot);
    }

    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        boolean fermer = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            fermer = true;
        }
        try {
            verifier(c, false);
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
            verifier(c, true);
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
            String aeroport = PoussinWorkflowUtil.texte(c,
                    "select idreceptionaeroport from receptionpoussinsite where id=?", id);
            PoussinWorkflowUtil.exigerDateApres(c,
                    PoussinWorkflowUtil.date(c, "select daty from receptionpoussinsite where id=?", id),
                    "select daty from receptionpoussinaeroport where id=?", aeroport,
                    "r\u00e9ception site", "r\u00e9ception a\u00e9roport");
            double ecart = PoussinWorkflowUtil.nombre(c,
                    "select abs(a.qterecus-nvl(sum(d.qte),0)) from receptionpoussinsite r join receptionpoussinaeroport a on a.id=r.idreceptionaeroport left join receptionpoussinsitedetail d on d.idmere=r.id where r.id=? and a.etat=11 group by a.qterecus",
                    id);
            double n = PoussinWorkflowUtil.nombre(c, "select count(*) from receptionpoussinsitedetail where idmere=?",
                    id);
            if (n == 0 || ecart > 0.0001)
                throw new Exception("Les quantit\u00e9s de la r\u00e9ception site sont incoh\u00e9rentes");
            return super.validerObject(u, c);
        } finally {
            if (fermer)
                c.close();
        }
    }

    public double getQteMorte() {
        double s = 0;
        if (getFille() != null)
            for (Object o : getFille()) {
                ReceptionPoussinSiteDetail d = (ReceptionPoussinSiteDetail) o;
                if (d.getSante() == 0)
                    s += d.getQte();
            }
        return s;
    }

    public double getQteVivante() {
        double s = 0;
        if (getFille() != null)
            for (Object o : getFille()) {
                ReceptionPoussinSiteDetail d = (ReceptionPoussinSiteDetail) o;
                if (d.getSante() > 0)
                    s += d.getQte();
            }
        return s;
    }

    public String getId() {
        return id;
    }

    public void setId(String v) {
        id = v;
    }

    public String getIdReceptionAeroport() {
        return idReceptionAeroport;
    }

    public void setIdReceptionAeroport(String v) {
        idReceptionAeroport = v;
    }

    public String getIdLot() {
        return idLot;
    }

    public void setIdLot(String v) {
        idLot = v;
    }

    public String getRemarque() {
        return remarque;
    }

    public void setRemarque(String v) {
        remarque = v;
    }

    public Date getDaty() {
        return daty;
    }

    public void setDaty(Date v) {
        daty = v;
    }

    public int getEtat() {
        return etat;
    }

    public void setEtat(int v) {
        etat = v;
    }
}
