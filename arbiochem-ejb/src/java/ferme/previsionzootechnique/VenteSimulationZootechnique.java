package ferme.previsionzootechnique;

import java.math.BigDecimal;
import java.sql.Date;
import java.util.ArrayList;
import java.util.List;

/** Vente purement hypothétique : aucun document commercial n'est créé. */
public class VenteSimulationZootechnique {
    public static final String LOT_REPRODUCTRICE = "REPRODUCTRICE";
    public static final String LOT_POUSSIN = "POUSSIN";
    public static final String LOT_OEUF = "OEUF";
    public static final String LOT_AVOIR = "AVOIR";

    public static class Prelevement {
        private String typeStock, referenceLot;
        private Date dateLot;
        private double quantite;
        private BigDecimal montant = BigDecimal.ZERO;

        public Prelevement(String typeStock, String referenceLot, Date dateLot,
                double quantite, BigDecimal montant) {
            this.typeStock = typeStock;
            this.referenceLot = referenceLot;
            this.dateLot = dateLot;
            this.quantite = quantite;
            this.montant = montant == null ? BigDecimal.ZERO : montant;
        }

        public String getTypeStock() { return typeStock; }
        public String getReferenceLot() { return referenceLot; }
        public Date getDateLot() { return dateLot; }
        public double getQuantite() { return quantite; }
        public BigDecimal getMontant() { return montant; }
    }

    private String id, idSimulation, idClient, clientLibelle, remarque;
    private Date dateVente;
    private double qtePoulets, qteOeufs, pouletsAvant, pouletsApres, oeufsAvant, oeufsApres;
    private BigDecimal prixPoulet = BigDecimal.ZERO, prixOeuf = BigDecimal.ZERO;
    private BigDecimal montantTotal = BigDecimal.ZERO, montantAvoir = BigDecimal.ZERO;
    private final List<Prelevement> prelevements = new ArrayList<Prelevement>();

    public String getId() { return id; }
    public void setId(String v) { id = v; }
    public String getIdSimulation() { return idSimulation; }
    public void setIdSimulation(String v) { idSimulation = v; }
    public String getIdClient() { return idClient; }
    public void setIdClient(String v) { idClient = v; }
    public String getClientLibelle() { return clientLibelle; }
    public void setClientLibelle(String v) { clientLibelle = v; }
    public String getRemarque() { return remarque; }
    public void setRemarque(String v) { remarque = v; }
    public Date getDateVente() { return dateVente; }
    public void setDateVente(Date v) { dateVente = v; }
    public double getQtePoulets() { return qtePoulets; }
    public void setQtePoulets(double v) { qtePoulets = v; }
    public double getQteOeufs() { return qteOeufs; }
    public void setQteOeufs(double v) { qteOeufs = v; }
    public BigDecimal getPrixPoulet() { return prixPoulet; }
    public void setPrixPoulet(BigDecimal v) { prixPoulet = v == null ? BigDecimal.ZERO : v; }
    public BigDecimal getPrixOeuf() { return prixOeuf; }
    public void setPrixOeuf(BigDecimal v) { prixOeuf = v == null ? BigDecimal.ZERO : v; }
    public BigDecimal getMontantTotal() { return montantTotal; }
    public void setMontantTotal(BigDecimal v) { montantTotal = v == null ? BigDecimal.ZERO : v; }
    public BigDecimal getMontantAvoir() { return montantAvoir; }
    public void setMontantAvoir(BigDecimal v) { montantAvoir = v == null ? BigDecimal.ZERO : v; }
    public double getPouletsAvant() { return pouletsAvant; }
    public void setPouletsAvant(double v) { pouletsAvant = v; }
    public double getPouletsApres() { return pouletsApres; }
    public void setPouletsApres(double v) { pouletsApres = v; }
    public double getOeufsAvant() { return oeufsAvant; }
    public void setOeufsAvant(double v) { oeufsAvant = v; }
    public double getOeufsApres() { return oeufsApres; }
    public void setOeufsApres(double v) { oeufsApres = v; }
    public List<Prelevement> getPrelevements() { return prelevements; }
    public BigDecimal getNetAPayer() { return montantTotal.subtract(montantAvoir).max(BigDecimal.ZERO); }
}
