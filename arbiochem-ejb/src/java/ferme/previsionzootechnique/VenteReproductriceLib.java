package ferme.previsionzootechnique;

public class VenteReproductriceLib extends VenteReproductrice {
    private String idLotLib, etatLib;
    public VenteReproductriceLib()throws Exception{setNomTable("VENTEREPRODUCTRICE_LIB");}
    public String getIdLotLib(){return idLotLib;} public void setIdLotLib(String v){idLotLib=v;}
    public String getEtatLib(){return etatLib;} public void setEtatLib(String v){etatLib=v;}
}
