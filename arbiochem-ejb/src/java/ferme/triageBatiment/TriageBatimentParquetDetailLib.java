package ferme.triageBatiment;

public class TriageBatimentParquetDetailLib extends TriageBatimentParquetDetail{
    String idBatimentLib, idParquetLib, idQualiteLib, idSexeLib,idLot,idBatimentDestinationLib,idParquetDestinationLib,santeLib;
    public TriageBatimentParquetDetailLib() throws Exception {
        this.setNomTable("TRIAGEBATPARQUETDETAIL_LIB");
    }

    public String getIdBatimentLib() {
        return idBatimentLib;
    }

    public void setIdBatimentLib(String idBatimentLib) {
        this.idBatimentLib = idBatimentLib;
    }

    public String getIdParquetLib() {
        return idParquetLib;
    }

    public void setIdParquetLib(String idParquetLib) {
        this.idParquetLib = idParquetLib;
    }

    public String getIdQualiteLib() {
        return idQualiteLib;
    }

    public void setIdQualiteLib(String idQualiteLib) {
        this.idQualiteLib = idQualiteLib;
    }

    public String getIdSexeLib() {
        return idSexeLib;
    }

    public void setIdSexeLib(String idSexeLib) {
        this.idSexeLib = idSexeLib;
    }

    public String getIdLot() {
        return idLot;
    }

    public void setIdLot(String idLot) {
        this.idLot = idLot;
    }
    public String getIdBatimentDestinationLib(){return idBatimentDestinationLib;} public void setIdBatimentDestinationLib(String v){idBatimentDestinationLib=v;}
    public String getIdParquetDestinationLib(){return idParquetDestinationLib;} public void setIdParquetDestinationLib(String v){idParquetDestinationLib=v;}
    public String getSanteLib(){return santeLib;} public void setSanteLib(String v){santeLib=v;}
}
