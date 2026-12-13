package ferme.previsionzootechnique;

import java.sql.Date;

public class ParametresPrevisionZootechnique {
    public static final String MODE_LOT = "LOT_REEL";
    public static final String MODE_SIMULATION = "SIMULATION";
    public static final String MODE_OBJECTIF = "OBJECTIF_POUSSINS";
    public static final String MODE_EFFECTIF = "EFFECTIF_INITIAL";
    public static final String FREQUENCE_JOUR = "JOUR";
    public static final String FREQUENCE_SEMAINE = "SEMAINE";
    public static final String FREQUENCE_MOIS = "MOIS";

    private String idSimulation, libelle, mode, idLot, idProgramme, frequence;
    private Date dateEclosion, dateMiseEnParquet, dateReference, dateDebut, dateFin;
    private int annee;
    private int intervalleFrequence = 1, delaiIncubation = 21,
            dureeVieSemaines = 72, effectifMale;
    private double effectifSimulation, besoinPoussins;

    public String getIdSimulation() { return idSimulation; }
    public void setIdSimulation(String v) { idSimulation=v; }
    public String getLibelle() { return libelle; }
    public void setLibelle(String v) { libelle=v; }

    public String getMode() { return mode; }
    public void setMode(String v) { mode = v; }
    public String getIdLot() { return idLot; }
    public void setIdLot(String v) { idLot = v; }
    public String getIdProgramme() { return idProgramme; }
    public void setIdProgramme(String v) { idProgramme = v; }
    public String getFrequence() { return frequence; }
    public void setFrequence(String v) { frequence = v; }
    public Date getDateEclosion() { return dateEclosion; }
    public void setDateEclosion(Date v) { dateEclosion = v; }
    public Date getDateMiseEnParquet() { return dateMiseEnParquet; }
    public void setDateMiseEnParquet(Date v) { dateMiseEnParquet = v; }
    public Date getDateReference() { return dateReference; }
    public void setDateReference(Date v) { dateReference = v; }
    public int getAnnee() { return annee; }
    public void setAnnee(int v) { annee = v; }
    public double getEffectifSimulation() { return effectifSimulation; }
    public void setEffectifSimulation(double v) { effectifSimulation = v; }
    public int getEffectifMale() { return effectifMale; }
    public void setEffectifMale(int v) { effectifMale = v; }
    public double getEffectifVivantInitial() { return effectifSimulation + effectifMale; }
    public Date getDateDebut() { return dateDebut; }
    public void setDateDebut(Date v) { dateDebut=v; }
    public Date getDateFin() { return dateFin; }
    public void setDateFin(Date v) { dateFin=v; }
    public int getIntervalleFrequence() { return intervalleFrequence; }
    public void setIntervalleFrequence(int v) { intervalleFrequence=v; }
    public int getDelaiIncubation() { return delaiIncubation; }
    public void setDelaiIncubation(int v) { delaiIncubation=v; }
    public int getDureeVieSemaines() { return dureeVieSemaines; }
    public void setDureeVieSemaines(int v) { dureeVieSemaines=v; }
    public double getBesoinPoussins() { return besoinPoussins; }
    public void setBesoinPoussins(double v) { besoinPoussins=v; }
}
