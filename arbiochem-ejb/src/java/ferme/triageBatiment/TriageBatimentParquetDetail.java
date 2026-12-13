package ferme.triageBatiment;

import bean.ClassFille;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;

public class TriageBatimentParquetDetail extends ClassFille {
    private String id, idmere, idbatiment, idparquet, idsexe, idqualite, idbatimentDestination, idparquetDestination;
    private int qte, sante;

    public TriageBatimentParquetDetail() throws Exception {
        setNomTable("TRIAGEBATIMENTPARQUETDETAIL");
        setNomClasseMere("ferme.triageBatiment.TriageBatimentParquet");
        setLiaisonMere("idmere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("TBD", "getseq_triagebatparquetdetail");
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
    public String getNomClasseMere() {
        return "ferme.triageBatiment.TriageBatimentParquet";
    }

    @Override
    public String getLiaisonMere() {
        return "idmere";
    }

    public void verifierValeurs(Connection c) throws Exception {
        if (idsexe == null || idsexe.trim().isEmpty()
                || PoussinWorkflowUtil.nombre(c, "select count(*) from sexe where id=?", idsexe) == 0)
            throw new Exception("Le sexe est obligatoire et doit \u00eatre reconnu");
        if (qte <= 0)
            throw new Exception("La quantit\u00e9 tri\u00e9e doit \u00eatre sup\u00e9rieure \u00e0 z\u00e9ro");
        if (sante < 1 || sante > 10)
            throw new Exception("L'\u00e9tat de sant\u00e9 doit \u00eatre compris entre 1 et 10");
        PoussinWorkflowUtil.exigerCompartiment(c, idbatimentDestination, idparquetDestination);
        idbatiment = idbatimentDestination;
        idparquet = idparquetDestination;
    }

    @Override
    public void controler(Connection c) throws Exception {
        super.controler(c);
        verifierValeurs(c);
    }

    public String getId() {
        return id;
    }

    public void setId(String v) {
        id = v;
    }

    public String getIdmere() {
        return idmere;
    }

    public void setIdmere(String v) {
        idmere = v;
    }

    public String getIdbatiment() {
        return idbatiment;
    }

    public void setIdbatiment(String v) {
        idbatiment = v;
    }

    public String getIdparquet() {
        return idparquet;
    }

    public void setIdparquet(String v) {
        idparquet = v;
    }

    public String getIdsexe() {
        return idsexe;
    }

    public void setIdsexe(String v) {
        idsexe = v;
    }

    public String getIdqualite() {
        return idqualite;
    }

    public void setIdqualite(String v) {
        idqualite = v;
    }

    public int getQte() {
        return qte;
    }

    public void setQte(int v) {
        qte = v;
    }

    public int getSante() {
        return sante;
    }

    public void setSante(int v) {
        sante = v;
    }

    public String getIdBatimentDestination() {
        return idbatimentDestination;
    }

    public void setIdBatimentDestination(String v) {
        idbatimentDestination = v;
    }

    public String getIdParquetDestination() {
        return idparquetDestination;
    }

    public void setIdParquetDestination(String v) {
        idparquetDestination = v;
    }
}










