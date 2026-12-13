package cinema;

import java.sql.Connection;
import java.sql.Timestamp;

public class ReservationCinema extends CinemaObjet {
    private String idSeance, idClient, statut, tokenOperation, creePar;
    private Timestamp dateReservation;

    public ReservationCinema() { setNomTable("CINEMA_RESERVATION"); }
    public String getIdSeance() { return idSeance; }
    public void setIdSeance(String idSeance) { this.idSeance = idSeance; }
    public String getIdClient() { return idClient; }
    public void setIdClient(String idClient) { this.idClient = idClient; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public String getTokenOperation() { return tokenOperation; }
    public void setTokenOperation(String tokenOperation) { this.tokenOperation = tokenOperation; }
    public String getCreePar() { return creePar; }
    public void setCreePar(String creePar) { this.creePar = creePar; }
    public Timestamp getDateReservation() { return dateReservation; }
    public void setDateReservation(Timestamp dateReservation) { this.dateReservation = dateReservation; }

    @Override
    public void construirePK(Connection c) throws Exception {
        setId(prochainId(c, "SEQ_CINEMA_RES", "CRES"));
    }
}
