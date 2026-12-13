package ferme.previsionzootechnique;

import java.sql.Date;

public class EvenementSimulationZootechnique {
    public static final String MORTALITE="MORTALITE_REPRODUCTRICE";
    public static final String VENTE_REPRODUCTRICE="VENTE_REPRODUCTRICE";
    public static final String ENTREE_REPRODUCTRICE="ENTREE_REPRODUCTRICE";
    public static final String VENTE_POUSSIN="VENTE_POUSSIN";
    private String id,idSimulation,typeEvenement,remarque;
    private Date daty;
    private double qte;
    public String getId(){return id;} public void setId(String v){id=v;}
    public String getIdSimulation(){return idSimulation;} public void setIdSimulation(String v){idSimulation=v;}
    public String getTypeEvenement(){return typeEvenement;} public void setTypeEvenement(String v){typeEvenement=v;}
    public String getRemarque(){return remarque;} public void setRemarque(String v){remarque=v;}
    public Date getDaty(){return daty;} public void setDaty(Date v){daty=v;}
    public double getQte(){return qte;} public void setQte(double v){qte=v;}
}
