package ferme.previsionzootechnique;

import java.sql.Date;

public class LignePrevisionZootechnique {
    private String libelle;
    private Date dateDebut, dateFin;
    private int ageSemaineDebut = -1, ageSemaineFin = -1, joursTotal, joursActifs, joursCouverts;
    private double effectifDebut, entrees, mortaliteTheorique, mortaliteReelle, ventes,
            effectifFin, oeufsPrevus, oeufsACouver, oeufsFertiles, poussinsPrevus,
            besoinPoussins, ecartPoussins, ventePoussins, stockPoussinsFin,
            venteOeufsSimulee, ventePouletsSimulee, stockOeufsFin,
            finVieTheorique;

    public void ajouter(Date date, int age, double debut, double entree, double mortTheo,
            double mortReelle, double vente, double fin, double oeufs, double oac,
            double fertiles, double poussins, boolean actif, boolean couvert) {
        ajouter(date,age,debut,entree,mortTheo,mortReelle,vente,fin,oeufs,oac,fertiles,poussins,0,0,0,0,actif,couvert);
    }

    public void ajouter(Date date, int age, double debut, double entree, double mortTheo,
            double mortReelle, double vente, double fin, double oeufs, double oac,
            double fertiles, double poussins, double besoin, double ecart, double ventePoussin,
            double stockPoussins,
            boolean actif, boolean couvert) {
        if (dateDebut == null) {
            dateDebut = date;
            effectifDebut = debut;
            ageSemaineDebut = age;
        }
        dateFin = date;
        ageSemaineFin = age;
        joursTotal++;
        if (actif) joursActifs++;
        if (couvert) joursCouverts++;
        entrees += entree;
        mortaliteTheorique += mortTheo;
        mortaliteReelle += mortReelle;
        ventes += vente;
        effectifFin = fin;
        oeufsPrevus += oeufs;
        oeufsACouver += oac;
        oeufsFertiles += fertiles;
        poussinsPrevus += poussins;
        besoinPoussins += besoin;
        ecartPoussins += ecart;
        ventePoussins += ventePoussin;
        stockPoussinsFin = stockPoussins;
    }

    public String getStatutCouverture() {
        if (joursActifs == 0) return "Aucun effectif";
        if (joursCouverts == joursActifs) return "Programme complet";
        if (joursCouverts == 0) return "Programme absent";
        return "Programme partiel (" + joursCouverts + "/" + joursActifs + " jours)";
    }

    public String getLibelle() { return libelle; }
    public void setLibelle(String v) { libelle = v; }
    public Date getDateDebut() { return dateDebut; }
    public Date getDateFin() { return dateFin; }
    public int getAgeSemaineDebut() { return ageSemaineDebut; }
    public int getAgeSemaineFin() { return ageSemaineFin; }
    public int getJoursTotal() { return joursTotal; }
    public int getJoursActifs() { return joursActifs; }
    public int getJoursCouverts() { return joursCouverts; }
    public double getEffectifDebut() { return effectifDebut; }
    public double getEntrees() { return entrees; }
    public double getMortaliteTheorique() { return mortaliteTheorique; }
    public double getMortaliteReelle() { return mortaliteReelle; }
    public double getVentes() { return ventes; }
    public double getEffectifFin() { return effectifFin; }
    public double getOeufsPrevus() { return oeufsPrevus; }
    public double getOeufsACouver() { return oeufsACouver; }
    public double getOeufsFertiles() { return oeufsFertiles; }
    public double getPoussinsPrevus() { return poussinsPrevus; }
    public double getBesoinPoussins() { return besoinPoussins; }
    public double getEcartPoussins() { return ecartPoussins; }
    public double getVentePoussins() { return ventePoussins; }
    public double getStockPoussinsFin() { return stockPoussinsFin; }
    public double getVenteOeufsSimulee() { return venteOeufsSimulee; }
    public void setVenteOeufsSimulee(double v) { venteOeufsSimulee = v; }
    public double getVentePouletsSimulee() { return ventePouletsSimulee; }
    public void setVentePouletsSimulee(double v) { ventePouletsSimulee = v; }
    public double getStockOeufsFin() { return stockOeufsFin; }
    public void setStockOeufsFin(double v) { stockOeufsFin = v; }
    public void ajouterStocksSimules(double ventePoulets, double venteOeufs,
            double stockOeufs) {
        ventePouletsSimulee += ventePoulets;
        venteOeufsSimulee += venteOeufs;
        stockOeufsFin = stockOeufs;
    }
    public double getFinVieTheorique() { return finVieTheorique; }
    public void ajouterFinVieTheorique(double v) { finVieTheorique += v; }
}
