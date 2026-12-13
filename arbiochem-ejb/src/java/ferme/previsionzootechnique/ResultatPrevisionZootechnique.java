package ferme.previsionzootechnique;

import java.util.ArrayList;
import java.util.List;

public class ResultatPrevisionZootechnique {
    private String mode, lotLibelle, programmeLibelle, soucheLibelle, frequence;
    private final List<LignePrevisionZootechnique> mois = new ArrayList<LignePrevisionZootechnique>();
    private final List<LignePrevisionZootechnique> details = new ArrayList<LignePrevisionZootechnique>();
    private final List<LignePrevisionZootechnique> jours = new ArrayList<LignePrevisionZootechnique>();
    private final List<String> avertissements = new ArrayList<String>();
    private double effectifInitialNecessaire;

    public double getEffectifInitialNecessaire() { return effectifInitialNecessaire; }
    public void setEffectifInitialNecessaire(double v) { effectifInitialNecessaire = v; }
    public double getEffectifFinal() { return mois.isEmpty() ? 0 : mois.get(mois.size() - 1).getEffectifFin(); }
    public double getStockPoussinsFinal() { return mois.isEmpty() ? 0 : mois.get(mois.size() - 1).getStockPoussinsFin(); }
    public double getStockOeufsFinal() { return mois.isEmpty() ? 0 : mois.get(mois.size() - 1).getStockOeufsFin(); }
    public double getTotalBesoin() {
        double total = 0;
        for (LignePrevisionZootechnique ligne : mois) total += ligne.getBesoinPoussins();
        return total;
    }
    public double getTotalEcart() {
        double total = 0;
        for (LignePrevisionZootechnique ligne : jours)
            if (ligne.getBesoinPoussins() > 0) total += ligne.getEcartPoussins();
        return total;
    }
    public double getTotalVentePoussins() {
        double total = 0;
        for (LignePrevisionZootechnique ligne : mois) total += ligne.getVentePoussins();
        return total;
    }

    public double getTotalOeufs() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getOeufsPrevus();
        return v;
    }

    public double getTotalOac() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getOeufsACouver();
        return v;
    }

    public double getTotalPoussins() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getPoussinsPrevus();
        return v;
    }

    public double getTotalMortaliteReelle() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getMortaliteReelle();
        return v;
    }

    public double getTotalFinVieTheorique() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getFinVieTheorique();
        return v;
    }

    public double getTotalVentes() {
        double v = 0;
        for (LignePrevisionZootechnique l : mois)
            v += l.getVentes();
        return v;
    }

    public String getMode() {
        return mode;
    }

    public void setMode(String v) {
        mode = v;
    }

    public String getLotLibelle() {
        return lotLibelle;
    }

    public void setLotLibelle(String v) {
        lotLibelle = v;
    }

    public String getProgrammeLibelle() {
        return programmeLibelle;
    }

    public void setProgrammeLibelle(String v) {
        programmeLibelle = v;
    }

    public String getSoucheLibelle() {
        return soucheLibelle;
    }

    public void setSoucheLibelle(String v) {
        soucheLibelle = v;
    }

    public String getFrequence() {
        return frequence;
    }

    public void setFrequence(String v) {
        frequence = v;
    }

    public List<LignePrevisionZootechnique> getMois() {
        return mois;
    }

    public List<LignePrevisionZootechnique> getDetails() {
        return details;
    }

    public List<LignePrevisionZootechnique> getJours() { return jours; }

    public List<String> getAvertissements() {
        return avertissements;
    }
}
