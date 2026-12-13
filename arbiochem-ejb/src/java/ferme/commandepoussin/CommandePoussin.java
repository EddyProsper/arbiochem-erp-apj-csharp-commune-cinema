package ferme.commandepoussin;

import bean.ClassEtat;
import bean.ClassMAPTable;
import java.sql.Connection;
import java.sql.Date;

public class CommandePoussin extends ClassEtat {
    private String id, idFournisseur, idSouche, idLot, remarque;
    private Date daty;
    private double qteCommande;
    private double prixUnitaire;
    private double montantCommande;

    public CommandePoussin() throws Exception {
        setNomTable("COMMANDEPOUSSIN");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("CP", "GETSEQCOMMANDEPOUSSIN");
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

    private void verifier() throws Exception {
        if (daty == null)
            throw new Exception("La date de commande est obligatoire");
        if (idFournisseur == null || idFournisseur.trim().isEmpty())
            throw new Exception("Le fournisseur est obligatoire");
        if (idSouche == null || idSouche.trim().isEmpty())
            throw new Exception("La souche est obligatoire");
        if (idLot == null || idLot.trim().isEmpty())
            throw new Exception("Le lot est obligatoire");
        if (qteCommande <= 0)
            throw new Exception("La quantit\u00e9 command\u00e9e doit \u00eatre sup\u00e9rieure \u00e0 z\u00e9ro");
        if (prixUnitaire <= 0)
            throw new Exception("Le prix unitaire doit \u00eatre sup\u00e9rieur \u00e0 z\u00e9ro");
        montantCommande = qteCommande * prixUnitaire;
        
    }

    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        verifier();
        return super.createObject(u, c);
    }

    @Override
    public int updateObject(String u, Connection c) throws Exception {
        verifier();
        return super.updateObject(u, c);
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public String getIdFournisseur() {
        return idFournisseur;
    }

    public void setIdFournisseur(String idFournisseur) {
        this.idFournisseur = idFournisseur;
    }

    public String getIdSouche() {
        return idSouche;
    }

    public void setIdSouche(String idSouche) {
        this.idSouche = idSouche;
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

    public double getQteCommande() {
        return qteCommande;
    }

    public void setQteCommande(double qteCommande) {
        this.qteCommande = qteCommande;
    }

    public double getMontantCommande() {
        return montantCommande;
    }

    public void setMontantCommande(double montantCommande) {
        this.montantCommande = montantCommande;
    }

    public double getPrixUnitaire() {
        return prixUnitaire;
    }

    public void setPrixUnitaire(double prixUnitaire) {
        this.prixUnitaire = prixUnitaire;
    }
}
