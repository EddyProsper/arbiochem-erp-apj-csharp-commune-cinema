package ferme.commandepoussin;

import bean.ClassMAPTable;

/** Valorisation de l'occupation courante d'un compartiment, rattachée à sa commande. */
public class ValeurCompartimentCommande extends ClassMAPTable {
    private String id, idCommandePoussin, idBatiment, idParquet, idBatimentLib, idParquetLib;
    private double montantCommande, qteCommande, prixUnitaire, qteContenue, valeurCompartiment;

    public ValeurCompartimentCommande() {
        setNomTable("V_VALEUR_COMPARTIMENT_COMMANDE");
    }

    @Override public String getTuppleID() { return id; }
    @Override public String getAttributIDName() { return "id"; }

    public String getId() { return id; }
    public void setId(String v) { id = v; }
    public String getIdCommandePoussin() { return idCommandePoussin; }
    public void setIdCommandePoussin(String v) { idCommandePoussin = v; }
    public String getIdBatiment() { return idBatiment; }
    public void setIdBatiment(String v) { idBatiment = v; }
    public String getIdParquet() { return idParquet; }
    public void setIdParquet(String v) { idParquet = v; }
    public String getIdBatimentLib() { return idBatimentLib; }
    public void setIdBatimentLib(String v) { idBatimentLib = v; }
    public String getIdParquetLib() { return idParquetLib; }
    public void setIdParquetLib(String v) { idParquetLib = v; }
    public double getMontantCommande() { return montantCommande; }
    public void setMontantCommande(double v) { montantCommande = v; }
    public double getQteCommande() { return qteCommande; }
    public void setQteCommande(double v) { qteCommande = v; }
    public double getPrixUnitaire() { return prixUnitaire; }
    public void setPrixUnitaire(double v) { prixUnitaire = v; }
    public double getQteContenue() { return qteContenue; }
    public void setQteContenue(double v) { qteContenue = v; }
    public double getValeurCompartiment() { return valeurCompartiment; }
    public void setValeurCompartiment(double v) { valeurCompartiment = v; }
}
