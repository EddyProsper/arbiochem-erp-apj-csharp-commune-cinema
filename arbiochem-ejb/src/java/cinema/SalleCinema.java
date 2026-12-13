package cinema;

import java.sql.Connection;

public class SalleCinema extends CinemaObjet {
    private String nom;

    public SalleCinema() { setNomTable("CINEMA_SALLE"); }
    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }

    @Override
    public void construirePK(Connection c) throws Exception {
        setId(prochainId(c, "SEQ_CINEMA_SALLE", "SALLE"));
    }
}
