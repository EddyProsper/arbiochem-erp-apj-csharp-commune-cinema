package cinema;

import java.sql.Connection;
import java.sql.Timestamp;

public class SeanceCinema extends CinemaObjet {
    private String idFilm, idSalle, statut;
    private Timestamp dateDebut, dateFin;

    public SeanceCinema() { setNomTable("CINEMA_SEANCE"); }
    public String getIdFilm() { return idFilm; }
    public void setIdFilm(String idFilm) { this.idFilm = idFilm; }
    public String getIdSalle() { return idSalle; }
    public void setIdSalle(String idSalle) { this.idSalle = idSalle; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public Timestamp getDateDebut() { return dateDebut; }
    public void setDateDebut(Timestamp dateDebut) { this.dateDebut = dateDebut; }
    public Timestamp getDateFin() { return dateFin; }
    public void setDateFin(Timestamp dateFin) { this.dateFin = dateFin; }

    @Override
    public void construirePK(Connection c) throws Exception {
        setId(prochainId(c, "SEQ_CINEMA_SEANCE", "SEANCE"));
    }
}
