package cinema;

import java.sql.Connection;
import java.sql.Timestamp;

public class BilletCinema extends CinemaObjet {
    private String idReservation, idAchat, idSeance, idPlace, statut, idVenteDetail;
    private double prixApplique;
    private Timestamp dateCreation;

    public BilletCinema() { setNomTable("CINEMA_BILLET"); }
    public String getIdReservation() { return idReservation; }
    public void setIdReservation(String idReservation) { this.idReservation = idReservation; }
    public String getIdAchat() { return idAchat; }
    public void setIdAchat(String idAchat) { this.idAchat = idAchat; }
    public String getIdSeance() { return idSeance; }
    public void setIdSeance(String idSeance) { this.idSeance = idSeance; }
    public String getIdPlace() { return idPlace; }
    public void setIdPlace(String idPlace) { this.idPlace = idPlace; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public String getIdVenteDetail() { return idVenteDetail; }
    public void setIdVenteDetail(String idVenteDetail) { this.idVenteDetail = idVenteDetail; }
    public double getPrixApplique() { return prixApplique; }
    public void setPrixApplique(double prixApplique) { this.prixApplique = prixApplique; }
    public Timestamp getDateCreation() { return dateCreation; }
    public void setDateCreation(Timestamp dateCreation) { this.dateCreation = dateCreation; }

    @Override
    public void construirePK(Connection c) throws Exception {
        setId(prochainId(c, "SEQ_CINEMA_BILLET", "c"));
    }
}
