package cinema;

import java.sql.Connection;

public class FilmCinema extends CinemaObjet {
    private String titre, description, realisateur, genre, classification;
    private int dureeMinutes;

    public FilmCinema() { setNomTable("CINEMA_FILM"); }
    public String getTitre() { return titre; }
    public void setTitre(String titre) { this.titre = titre; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public String getRealisateur() { return realisateur; }
    public void setRealisateur(String realisateur) { this.realisateur = realisateur; }
    public String getGenre() { return genre; }
    public void setGenre(String genre) { this.genre = genre; }
    public String getClassification() { return classification; }
    public void setClassification(String classification) { this.classification = classification; }
    public int getDureeMinutes() { return dureeMinutes; }
    public void setDureeMinutes(int dureeMinutes) { this.dureeMinutes = dureeMinutes; }

    @Override
    public void construirePK(Connection c) throws Exception {
        setId(prochainId(c, "SEQ_CINEMA_FILM", "FILM"));
    }
}
