package ferme.previsionzootechnique;

import bean.ClassEtat;
import bean.ClassMAPTable;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;
import java.sql.Date;
import utilitaire.UtilDB;

public class VenteReproductrice extends ClassEtat {
    private String id, idLot, remarque;
    private Date daty;
    private double qte;

    public VenteReproductrice() throws Exception { setNomTable("VENTEREPRODUCTRICE"); }
    @Override public void construirePK(Connection c)throws Exception{preparePk("VRP","GETSEQVENTEREPRODUCTRICE");setId(makePK(c));}
    @Override public String getTuppleID(){return id;}
    @Override public String getAttributIDName(){return "id";}

    private void verifier(Connection c)throws Exception{
        if(daty==null)throw new Exception("La date de vente est obligatoire");
        if(qte<=0)throw new Exception("La quantit\u00e9 vendue doit \u00eatre sup\u00e9rieure \u00e0 z\u00e9ro");
        PoussinWorkflowUtil.exigerValide(c,"LOT",idLot,"Le lot");
        Date eclosion=PoussinWorkflowUtil.date(c,"select dateeclosion from lot where id=?",idLot);
        if(eclosion==null||daty.before(eclosion))throw new Exception("La vente ne peut pas pr\u00e9c\u00e9der l'\u00e9closion du lot");
    }

    @Override public ClassMAPTable createObject(String u,Connection c)throws Exception{
        boolean fermer=false;if(c==null){c=new UtilDB().GetConn();fermer=true;}try{verifier(c);return super.createObject(u,c);}finally{if(fermer)c.close();}
    }
    @Override public int updateObject(String u,Connection c)throws Exception{
        boolean fermer=false;if(c==null){c=new UtilDB().GetConn();fermer=true;}try{verifier(c);return super.updateObject(u,c);}finally{if(fermer)c.close();}
    }
    @Override public Object validerObject(String u,Connection c)throws Exception{
        boolean fermer=false;if(c==null){c=new UtilDB().GetConn();fermer=true;}try{
            String lot=PoussinWorkflowUtil.texte(c,"select idlot from ventereproductrice where id=?",id);
            double vente=PoussinWorkflowUtil.nombre(c,"select qte from ventereproductrice where id=?",id);
            Date date=PoussinWorkflowUtil.date(c,"select daty from ventereproductrice where id=?",id);
            double femelles=PoussinWorkflowUtil.nombre(c,"select nvl(sum(d.qte),0) from triagebatimentparquet t join triagebatimentparquetdetail d on d.idmere=t.id where t.idlot=? and t.etat=11 and d.idsexe='0' and t.daty<=? and not exists(select 1 from triagebatimentparquet t2 where t2.idlot=t.idlot and t2.idplacement=t.idplacement and t2.etat=11 and t2.daty<=? and (t2.daty>t.daty or (t2.daty=t.daty and t2.id>t.id)))",lot,date,date);
            double morts=PoussinWorkflowUtil.nombre(c,"select nvl(sum(d.mortalite),0) from suivijournalier s join suivijournalierdetail d on d.idmere=s.id where s.idlot=? and s.daty<=?",lot,date);
            double autres=PoussinWorkflowUtil.nombre(c,"select nvl(sum(qte),0) from ventereproductrice where idlot=? and etat=11 and daty<=? and id<>?",lot,date,id);
            if(vente>Math.max(0,femelles-morts-autres))throw new Exception("La vente d\u00e9passe les femelles disponibles \u00e0 cette date ("+Math.max(0,femelles-morts-autres)+")");
            return super.validerObject(u,c);
        }finally{if(fermer)c.close();}
    }

    public String getId(){return id;} public void setId(String v){id=v;}
    public String getIdLot(){return idLot;} public void setIdLot(String v){idLot=v;}
    public Date getDaty(){return daty;} public void setDaty(Date v){daty=v;}
    public double getQte(){return qte;} public void setQte(double v){qte=v;}
    public String getRemarque(){return remarque;} public void setRemarque(String v){remarque=v;}
}
