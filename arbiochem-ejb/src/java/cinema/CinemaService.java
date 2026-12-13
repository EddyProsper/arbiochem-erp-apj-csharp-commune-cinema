package cinema;

import caisse.MvtCaisse;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import utilitaire.UtilDB;
import utilitaire.Utilitaire;
import vente.Vente;
import vente.VenteDetailsArbiochem;

/**
 * Service transactionnel du module cin\u00E9ma.
 * Les places physiques sont verrouill\u00E9es avant chaque r\u00E9servation ou achat.
 * La facture et les billets sont cr\u00E9\u00E9s dans la m\u00EAme transaction Oracle.
 */
public class CinemaService {
    public static final String DISPONIBLE = "DISPONIBLE";
    public static final String RESERVEE = "RESERVEE";
    public static final String VENDUE = "VENDUE";
    private static final String MAGASIN_VENTE = "PNTVNT001";
    private static final String COMPTE_VENTE = "706";
    private static final String UNITE = "UNT00005";

    public static class Choix {
        public String id, libelle;
        public Choix(String id, String libelle) { this.id = id; this.libelle = libelle; }
    }

    public static class RangeeInfo {
        public String id, idSalle, code;
        public int ordre;
    }

    public static class RemiseInfo {
        public String id, idSalle, categorieReservee, categorieRemise;
        public String codeReserve, codeRemise;
        public int nombrePlace, nombrePlaceRemise;
        public BigDecimal valeur;
    }

    public static class SeanceInfo {
        public String id, idFilm, film, idSalle, salle, statut;
        public String realisateur, genre, classification, description;
        public int dureeMinutes, billetsVendus;
        public BigDecimal totalBilletsVendus = BigDecimal.ZERO;
        public Timestamp debut, fin;
    }

    public static class PlaceInfo {
        public String id, code, idRangee, rangee, statut = DISPONIBLE;
        public String idClient, client, idBillet, idReservation;
        public int ordre, numero;
        public BigDecimal prix = BigDecimal.ZERO, prixActuel = BigDecimal.ZERO;
    }

    public static class ReservationInfo {
        public String id, idSeance, film, salle, idClient, client, statut, places;
        public Timestamp dateReservation, debut;
        public BigDecimal montantReserve = BigDecimal.ZERO, montantActuel = BigDecimal.ZERO;
    }

    public static class AchatInfo {
        public String id, idSeance, film, idClient, client, idVente, statut, places;
        public String idMvtCaisse;
        public Timestamp dateAchat;
        public BigDecimal montant = BigDecimal.ZERO, paye = BigDecimal.ZERO,
                reste = BigDecimal.ZERO;
    }

    public static class ResultatOperation {
        public String id, idVente, idMvtCaisse, message;
        public BigDecimal montant = BigDecimal.ZERO, paye = BigDecimal.ZERO,
                reste = BigDecimal.ZERO;
    }

    private static class PlaceVerrouillee extends PlaceInfo {
        String idFilm, film, idSalle, reservationClient;
    }

    public List<SeanceInfo> listerSeances() throws Exception {
        List<SeanceInfo> resultat = new ArrayList<SeanceInfo>();
        String sql = "select s.id,s.idfilm,f.titre,s.idsalle,sa.nom,s.date_debut,s.date_fin,s.statut," 
                + "f.realisateur,f.genre,f.classification,f.description,f.duree_minutes,"
                + "(select count(*) from cinema_billet b where b.idseance=s.id and b.statut='VENDUE'),"
                + "(select nvl(sum(b.prix_applique),0) from cinema_billet b "
                + "where b.idseance=s.id and b.statut='VENDUE') "
                + "from cinema_seance s join cinema_film f on f.id=s.idfilm "
                + "join cinema_salle sa on sa.id=s.idsalle where s.etat=1 "
                + "order by s.date_debut,s.id";
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                SeanceInfo x = new SeanceInfo();
                x.id = rs.getString(1); x.idFilm = rs.getString(2); x.film = rs.getString(3);
                x.idSalle = rs.getString(4); x.salle = rs.getString(5);
                x.debut = rs.getTimestamp(6); x.fin = rs.getTimestamp(7); x.statut = rs.getString(8);
                x.realisateur = rs.getString(9); x.genre = rs.getString(10);
                x.classification = rs.getString(11);
                x.description = rs.getString(12); x.dureeMinutes = rs.getInt(13);
                x.billetsVendus = rs.getInt(14);
                x.totalBilletsVendus = rs.getBigDecimal(15);
                resultat.add(x);
            }
        }
        return resultat;
    }

    public List<PlaceInfo> chargerPlan(String idSeance) throws Exception {
        if (vide(idSeance)) return new ArrayList<PlaceInfo>();
        List<PlaceInfo> resultat = new ArrayList<PlaceInfo>();
        String sql = "select p.id,p.code,r.id,r.code,r.ordre_affichage,p.numero," 
                + "(select td.prix from cinema_tarif_date td where td.idfilm=s.idfilm and td.idrangee=r.id "
                + "and td.date_effet<=s.date_debut and td.date_effet=(select max(td2.date_effet) "
                + "from cinema_tarif_date td2 where td2.idfilm=td.idfilm and td2.idrangee=td.idrangee "
                + "and td2.date_effet<=s.date_debut))," 
                + "nvl(b.statut,'DISPONIBLE'),b.id,b.idreservation,cr.idclient,c.nom,b.prix_applique,s.date_debut "
                + "from cinema_seance s join cinema_rangEE r on r.idsalle=s.idsalle and r.etat=1 "
                + "join cinema_place p on p.idrangee=r.id and p.etat=1 "
                + "left join cinema_billet b on b.idseance=s.id and b.idplace=p.id "
                + "and b.statut in ('RESERVEE','VENDUE') "
                + "left join cinema_reservation cr on cr.id=b.idreservation "
                + "left join client c on c.id=cr.idclient where s.id=? "
                + "order by r.ordre_affichage,p.numero";
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, idSeance);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    PlaceInfo x = new PlaceInfo();
                    x.id = rs.getString(1); x.code = rs.getString(2);
                    x.idRangee = rs.getString(3); x.rangee = rs.getString(4);
                    x.ordre = rs.getInt(5); x.numero = rs.getInt(6);
                    x.prixActuel = argent(rs.getBigDecimal(7));
                    x.prix = x.prixActuel;
                    x.statut = rs.getString(8);
                    x.idBillet = rs.getString(9); x.idReservation = rs.getString(10);
                    x.idClient = rs.getString(11); x.client = rs.getString(12);
                    if (rs.getBigDecimal(13) != null) x.prix = argent(rs.getBigDecimal(13));
                    resultat.add(x);
                }
            }
        }
        return resultat;
    }

    public List<Choix> listerClients() throws Exception {
        return choix("select id,nvl(nom,id) from client where nvl(estactif,1)<>0 order by nom,id");
    }

    public List<Choix> listerCaisses() throws Exception {
        return choix("select id,nvl(val,id) from caisse where etat=11 and nvl(actif,1)=1 "
                + "and compte is not null and id<>'CAIS001' order by val,id");
    }

    public List<Choix> listerModesPaiement() throws Exception {
        return choix("select id,nvl(val,id) from modepaiement order by val,id");
    }

    public List<Choix> listerFilms() throws Exception {
        return choix("select id,titre from cinema_film where etat=1 order by titre");
    }

    public List<Choix> listerSalles() throws Exception {
        return choix("select s.id,s.nom||' ('||count(p.id)||' places)' from cinema_salle s "
                + "left join cinema_rangee r on r.idsalle=s.id and r.etat=1 "
                + "left join cinema_place p on p.idrangee=r.id and p.etat=1 "
                + "where s.etat=1 group by s.id,s.nom order by s.nom");
    }

    public List<Choix> listerRangees() throws Exception {
        return choix("select r.id,s.nom||' - rang\u00E9e '||r.code from cinema_rangee r "
                + "join cinema_salle s on s.id=r.idsalle where r.etat=1 and s.etat=1 order by s.nom,r.ordre_affichage");
    }

    public List<RangeeInfo> listerRangeesSalle(String idSalle) throws Exception {
        List<RangeeInfo> lignes = new ArrayList<RangeeInfo>();
        if (vide(idSalle)) return lignes;
        try (Connection c = new UtilDB().GetConn(); PreparedStatement ps = c.prepareStatement(
                "select r.id,r.idsalle,r.code,r.ordre_affichage from cinema_rangee r "
              + "join cinema_salle s on s.id=r.idsalle where r.idsalle=? and r.etat=1 and s.etat=1 "
              + "order by r.ordre_affichage")) {
            ps.setString(1, idSalle);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    RangeeInfo x = new RangeeInfo();
                    x.id = rs.getString(1); x.idSalle = rs.getString(2);
                    x.code = rs.getString(3); x.ordre = rs.getInt(4); lignes.add(x);
                }
            }
        }
        return lignes;
    }

    public List<RemiseInfo> listerRemisesSalle(String idSalle) throws Exception {
        try (Connection c = new UtilDB().GetConn()) {
            return listerRemisesSalle(c,idSalle);
        }
    }

    private List<RemiseInfo> listerRemisesSalle(Connection c,String idSalle) throws Exception {
        List<RemiseInfo> lignes=new ArrayList<RemiseInfo>();
        if(vide(idSalle))return lignes;
        try(PreparedStatement ps=c.prepareStatement(
                "select m.id,m.idsalle,m.categorie_reservee,s.code,m.nombre_place,"
              + "m.categorie_remise,t.code,m.nombre_place_remise,m.valeur "
              + "from cinema_remise m join cinema_rangee s on s.id=m.categorie_reservee "
              + "join cinema_rangee t on t.id=m.categorie_remise where m.idsalle=? "
              + "order by s.ordre_affichage,m.id")) {
            ps.setString(1,idSalle);
            try(ResultSet rs=ps.executeQuery()){while(rs.next()){
                RemiseInfo x=new RemiseInfo();x.id=rs.getString(1);x.idSalle=rs.getString(2);
                x.categorieReservee=rs.getString(3);x.codeReserve=rs.getString(4);
                x.nombrePlace=rs.getInt(5);x.categorieRemise=rs.getString(6);
                x.codeRemise=rs.getString(7);x.nombrePlaceRemise=rs.getInt(8);
                x.valeur=rs.getBigDecimal(9);lignes.add(x);
            }}
        }
        return lignes;
    }

    public void definirRemisesSalle(String idSalle,List<RemiseInfo> regles) throws Exception {
        if(vide(idSalle)||regles==null)throw new Exception("Salle et règles de remise obligatoires.");
        try(Connection c=new UtilDB().GetConn()){c.setAutoCommit(false);try{
            try(PreparedStatement ps=c.prepareStatement(
                    "select id from cinema_salle where id=? and etat=1 for update")){
                ps.setString(1,idSalle);try(ResultSet rs=ps.executeQuery()){
                    if(!rs.next())throw new Exception("Salle active introuvable.");}}
            Set<String> rangees=new LinkedHashSet<String>();
            try(PreparedStatement ps=c.prepareStatement(
                    "select id from cinema_rangee where idsalle=? and etat=1")){
                ps.setString(1,idSalle);try(ResultSet rs=ps.executeQuery()){
                    while(rs.next())rangees.add(rs.getString(1));}}
            Set<String> sources=new LinkedHashSet<String>();
            for(RemiseInfo r:regles){
                if(!rangees.contains(r.categorieReservee)||!rangees.contains(r.categorieRemise)
                        ||r.categorieReservee.equals(r.categorieRemise)||!sources.add(r.categorieReservee)
                        ||r.nombrePlace<1||r.nombrePlaceRemise<1||r.valeur==null
                        ||r.valeur.compareTo(BigDecimal.ZERO)<=0
                        ||r.valeur.compareTo(BigDecimal.valueOf(100))>0)
                    throw new Exception("Règle de remise invalide : vérifiez les rangées, les quantités et le pourcentage.");
            }
            try(PreparedStatement ps=c.prepareStatement("delete from cinema_remise where idsalle=?")){
                ps.setString(1,idSalle);ps.executeUpdate();}
            for(RemiseInfo r:regles)try(PreparedStatement ps=c.prepareStatement(
                    "insert into cinema_remise(id,idsalle,categorie_reservee,nombre_place,"
                  + "categorie_remise,nombre_place_remise,valeur) values(?,?,?,?,?,?,?)")){
                ps.setString(1,prochainId(c,"SEQ_CINEMA_REMISE","REM"));
                ps.setString(2,idSalle);ps.setString(3,r.categorieReservee);
                ps.setInt(4,r.nombrePlace);ps.setString(5,r.categorieRemise);
                ps.setInt(6,r.nombrePlaceRemise);ps.setBigDecimal(7,r.valeur);
                ps.executeUpdate();}
            c.commit();
        }catch(Exception e){c.rollback();throw e;}}
    }

    public int supprimerToutesRemisesCinema() throws Exception {
        try(Connection c=new UtilDB().GetConn()){
            c.setAutoCommit(false);
            try(Statement s=c.createStatement()){
                int nombre=s.executeUpdate("delete from cinema_remise");
                c.commit();
                return nombre;
            }catch(Exception e){c.rollback();throw e;}
        }
    }

    public Map<String,BigDecimal> tarifsFilmSalle(String idFilm, String idSalle) throws Exception {
        return tarifsFilmSalle(idFilm, idSalle, new Timestamp(System.currentTimeMillis()));
    }

    public Map<String,BigDecimal> tarifsFilmSalle(String idFilm, String idSalle,
            Timestamp dateSeance) throws Exception {
        Map<String,BigDecimal> tarifs = new LinkedHashMap<String,BigDecimal>();
        if (vide(idFilm) || vide(idSalle)) return tarifs;
        try (Connection c = new UtilDB().GetConn(); PreparedStatement ps = c.prepareStatement(
                "select r.id,td.prix from cinema_rangee r join cinema_tarif_date td "
              + "on td.idrangee=r.id and td.idfilm=? and td.date_effet=(select max(t2.date_effet) "
              + "from cinema_tarif_date t2 where t2.idfilm=td.idfilm and t2.idrangee=td.idrangee "
              + "and t2.date_effet<=?) where r.idsalle=? and r.etat=1")) {
            ps.setString(1, idFilm); ps.setTimestamp(2, dateSeance); ps.setString(3, idSalle);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) tarifs.put(rs.getString(1), rs.getBigDecimal(2));
            }
        }
        return tarifs;
    }

    private List<Choix> choix(String sql) throws Exception {
        List<Choix> resultat = new ArrayList<Choix>();
        try (Connection c = new UtilDB().GetConn(); Statement s = c.createStatement();
             ResultSet rs = s.executeQuery(sql)) {
            while (rs.next()) resultat.add(new Choix(rs.getString(1), rs.getString(2)));
        }
        return resultat;
    }

    public ResultatOperation reserver(String idSeance, String idClient, String[] idsPlaces,
            String utilisateur, String token) throws Exception {
        verifierEntree(idSeance, idClient, idsPlaces, token);
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                ResultatOperation deja = reservationParToken(c, token);
                if (deja != null) { c.rollback(); return deja; }
                List<PlaceVerrouillee> places = verrouillerEtTarifer(c, idSeance, idsPlaces);
                for (PlaceVerrouillee place : places)
                    if (!DISPONIBLE.equals(place.statut))
                        throw new Exception("La place " + place.code + " n'est plus disponible.");
                appliquerRemises(c,places);
                String id = prochainId(c, "SEQ_CINEMA_RES", "CRES");
                try (PreparedStatement ps = c.prepareStatement(
                        "insert into cinema_reservation(id,idseance,idclient,date_reservation,statut," 
                      + "token_operation,cree_par) values(?,?,?,systimestamp,'ACTIVE',?,?)")) {
                    ps.setString(1,id); ps.setString(2,idSeance); ps.setString(3,idClient);
                    ps.setString(4,token); ps.setString(5,utilisateur); ps.executeUpdate();
                }
                for (PlaceVerrouillee place : places) {
                    try (PreparedStatement ps = c.prepareStatement(
                            "insert into cinema_billet(id,idreservation,idseance,idplace,prix_applique," 
                          + "statut,date_creation) values(?,?,?,?,?,'RESERVEE',systimestamp)")) {
                        ps.setString(1, prochainId(c,"SEQ_CINEMA_BILLET","BIL"));
                        ps.setString(2,id); ps.setString(3,idSeance); ps.setString(4,place.id);
                        ps.setBigDecimal(5,place.prix); ps.executeUpdate();
                    }
                }
                c.commit();
                ResultatOperation r = new ResultatOperation();
                r.id=id; r.message="R\u00E9servation " + id + " confirm\u00E9e pour " + places.size() + " place(s).";
                return r;
            } catch (Exception e) { c.rollback(); throw disponibilite(e); }
        }
    }

    public void annulerReservation(String idReservation, String utilisateur) throws Exception {
        if (vide(idReservation)) throw new Exception("R\u00E9servation obligatoire.");
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                String statut;
                try (PreparedStatement ps = c.prepareStatement(
                        "select statut from cinema_reservation where id=? for update")) {
                    ps.setString(1,idReservation);
                    try (ResultSet rs=ps.executeQuery()) {
                        if(!rs.next()) throw new Exception("R\u00E9servation introuvable.");
                        statut=rs.getString(1);
                    }
                }
                if (!"ACTIVE".equals(statut))
                    throw new Exception("Seule une r\u00E9servation active peut \u00EAtre annul\u00E9e.");
                try (PreparedStatement ps = c.prepareStatement(
                        "update cinema_billet set statut='ANNULEE' where idreservation=? and statut='RESERVEE'")) {
                    ps.setString(1,idReservation); ps.executeUpdate();
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "update cinema_reservation set statut='ANNULEE' where id=?")) {
                    ps.setString(1,idReservation); ps.executeUpdate();
                }
                c.commit();
            } catch(Exception e) { c.rollback(); throw e; }
        }
    }

    public ResultatOperation acheterReservation(String idReservation, String idCaisse,
            String idModePaiement, String utilisateur, String token) throws Exception {
        if (vide(idReservation) || vide(token))
            throw new Exception("R\u00E9servation et jeton obligatoires.");
        String idSeance = null, idClient = null;
        List<String> idsPlaces = new ArrayList<String>();
        try (Connection c = new UtilDB().GetConn()) {
            ResultatOperation deja = achatParToken(c, token);
            if (deja != null) return deja;
            try (PreparedStatement ps = c.prepareStatement(
                    "select r.idseance,r.idclient,b.idplace from cinema_reservation r "
                  + "join cinema_billet b on b.idreservation=r.id and b.statut='RESERVEE' "
                  + "where r.id=? and r.statut='ACTIVE' order by b.idplace")) {
                ps.setString(1, idReservation);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        idSeance = rs.getString(1);
                        idClient = rs.getString(2);
                        idsPlaces.add(rs.getString(3));
                    }
                }
            }
        }
        if (idsPlaces.isEmpty())
            throw new Exception("Cette r\u00E9servation n'a plus de places r\u00E9serv\u00E9es \u00E0 acheter.");
        return acheterInterne(idSeance, idClient, idsPlaces.toArray(new String[idsPlaces.size()]),
                utilisateur, token, idReservation, idCaisse, idModePaiement);
    }

    public ResultatOperation acheter(String idSeance, String idClient, String[] idsPlaces,
            String idCaisse, String idModePaiement, String utilisateur, String token) throws Exception {
        return acheterInterne(idSeance, idClient, idsPlaces, utilisateur, token, null,
                idCaisse, idModePaiement);
    }

    private ResultatOperation acheterInterne(String idSeance, String idClient, String[] idsPlaces,
            String utilisateur, String token, String idReservationAttendue,
            String idCaisse, String idModePaiement) throws Exception {
        verifierEntree(idSeance,idClient,idsPlaces,token);
        if(vide(idCaisse)||vide(idModePaiement))
            throw new Exception("Choisissez la caisse et le mode de paiement avant de confirmer l'achat.");
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                ResultatOperation r=acheterDansTransaction(c,idSeance,idClient,idsPlaces,
                        utilisateur,token,idReservationAttendue,idCaisse,idModePaiement);
                c.commit();
                return r;
            } catch(Exception e) { c.rollback(); throw disponibilite(e); }
        }
    }

    private ResultatOperation acheterDansTransaction(Connection c,String idSeance,String idClient,
            String[] idsPlaces,String utilisateur,String token,String idReservationAttendue,
            String idCaisse,String idModePaiement) throws Exception {
                ResultatOperation deja = achatParToken(c,token);
                if(deja!=null) return deja;
                List<PlaceVerrouillee> places = verrouillerEtTarifer(c,idSeance,idsPlaces);
                if(idReservationAttendue==null) appliquerRemises(c,places);
                BigDecimal total=BigDecimal.ZERO;
                for(PlaceVerrouillee p:places) {
                    if (idReservationAttendue != null &&
                            (!RESERVEE.equals(p.statut) || !idReservationAttendue.equals(p.idReservation)))
                        throw new Exception("La r\u00E9servation a chang\u00E9. Rechargez la liste avant de confirmer l'achat.");
                    if(VENDUE.equals(p.statut))
                        throw new Exception("La place " + p.code + " est d\u00E9j\u00E0 vendue.");
                    if(RESERVEE.equals(p.statut) && idReservationAttendue==null)
                        throw new Exception("La place " + p.code + " est r\u00E9serv\u00E9e. Confirmez l'achat depuis la liste des r\u00E9servations.");
                    if(RESERVEE.equals(p.statut) && !idClient.equals(p.reservationClient))
                        throw new Exception("La place " + p.code + " est r\u00E9serv\u00E9e par un autre client.");
                    total=total.add(p.prix);
                }
                String idAchat=prochainId(c,"SEQ_CINEMA_ACHAT","CACH");
                try(PreparedStatement ps=c.prepareStatement(
                        "insert into cinema_achat(id,idseance,idclient,date_achat,montant,statut," 
                      + "token_operation,cree_par) values(?,?,?,systimestamp,?,'EN_COURS',?,?)")) {
                    ps.setString(1,idAchat); ps.setString(2,idSeance); ps.setString(3,idClient);
                    ps.setBigDecimal(4,total); ps.setString(5,token); ps.setString(6,utilisateur);
                    ps.executeUpdate();
                }
                Vente vente=creerFacture(c,idAchat,idClient,places,utilisateur,total);
                Map<String,String> detailParRangee=new LinkedHashMap<String,String>();
                for(Object objet:vente.getFille()) {
                    VenteDetailsArbiochem d=(VenteDetailsArbiochem)objet;
                    detailParRangee.put(d.getIdOrigine(),d.getId());
                }
                for(PlaceVerrouillee p:places) {
                    String idDetail=detailParRangee.get(p.idRangee);
                    if(RESERVEE.equals(p.statut)) {
                        try(PreparedStatement ps=c.prepareStatement(
                                "update cinema_billet set statut='VENDUE',idachat=?," 
                              + "idventedetail=? where id=? and statut='RESERVEE'")) {
                            ps.setString(1,idAchat); ps.setString(2,idDetail);
                            ps.setString(3,p.idBillet);
                            if(ps.executeUpdate()!=1) throw new Exception("La place "+p.code+" a chang\u00E9 d'\u00E9tat.");
                        }
                    } else {
                        try(PreparedStatement ps=c.prepareStatement(
                                "insert into cinema_billet(id,idachat,idseance,idplace,prix_applique," 
                              + "statut,idventedetail,date_creation) values(?,?,?,?,?,'VENDUE',?,systimestamp)")) {
                            ps.setString(1,prochainId(c,"SEQ_CINEMA_BILLET","BIL"));
                            ps.setString(2,idAchat); ps.setString(3,idSeance); ps.setString(4,p.id);
                            ps.setBigDecimal(5,p.prix); ps.setString(6,idDetail); ps.executeUpdate();
                        }
                    }
                }
                try(PreparedStatement ps=c.prepareStatement(
                        "update cinema_reservation r set statut='CONVERTIE' where statut='ACTIVE' " 
                      + "and not exists(select 1 from cinema_billet b where b.idreservation=r.id " 
                      + "and b.statut='RESERVEE') and exists(select 1 from cinema_billet b " 
                      + "where b.idreservation=r.id and b.idachat=?)")) {
                    ps.setString(1,idAchat); ps.executeUpdate();
                }
                try(PreparedStatement ps=c.prepareStatement(
                        "update cinema_achat set idvente=?,statut='FACTUREE' where id=?")) {
                    ps.setString(1,vente.getId()); ps.setString(2,idAchat); ps.executeUpdate();
                }
                ResultatOperation paiement=encaisser(c,idAchat,vente.getId(),idClient,
                        idCaisse,idModePaiement,total,utilisateur,token);
                if(paiement.reste.signum()!=0)
                    throw new Exception("Le paiement int\u00E9gral de la facture n'a pas \u00E9t\u00E9 confirm\u00E9.");
                ResultatOperation r=new ResultatOperation();
                r.id=idAchat; r.idVente=vente.getId(); r.idMvtCaisse=paiement.idMvtCaisse;
                r.montant=total; r.paye=paiement.paye; r.reste=paiement.reste;
                r.message="Achat confirm\u00E9 : facture " + vente.getId() + " r\u00E9gl\u00E9e pour " + total + " Ar (" + paiement.idMvtCaisse + ").";
                return r;
    }

    private Vente creerFacture(Connection c,String idAchat,String idClient,
            List<PlaceVerrouillee> places,String utilisateur,BigDecimal total) throws Exception {
        Map<String,List<PlaceVerrouillee>> groupes=new LinkedHashMap<String,List<PlaceVerrouillee>>();
        for(PlaceVerrouillee p:places) {
            List<PlaceVerrouillee> liste=groupes.get(p.idRangee);
            if(liste==null) { liste=new ArrayList<PlaceVerrouillee>(); groupes.put(p.idRangee,liste); }
            liste.add(p);
        }
        VenteDetailsArbiochem[] details=new VenteDetailsArbiochem[groupes.size()];
        int index=0;
        String film=places.get(0).film;
        for(Map.Entry<String,List<PlaceVerrouillee>> entree:groupes.entrySet()) {
            List<PlaceVerrouillee> gp=entree.getValue();
            PlaceVerrouillee premier=gp.get(0);
            StringBuilder codes=new StringBuilder();
            for(PlaceVerrouillee p:gp) { if(codes.length()>0) codes.append(", "); codes.append(p.code); }
            VenteDetailsArbiochem d=new VenteDetailsArbiochem();
            d.setIdProduit("CINEMA_BILLET_" + premier.rangee);
            d.setIdOrigine(entree.getKey());
            d.setDesignation(couper("Lot de " + gp.size() + " billets " + film + " - places " + codes,250));
            d.setCompte(COMPTE_VENTE); d.setUnite(UNITE); d.setIdDevise("AR");
            BigDecimal montantLigne=BigDecimal.ZERO;
            for(PlaceVerrouillee p:gp) montantLigne=montantLigne.add(p.prix);
            // Une ligne par rangée conserve le produit APJ unique ; le détail des prix est par billet.
            d.setTauxDeChange(1); d.setQte(1); d.setPu(montantLigne.doubleValue());
            d.setMontant(montantLigne.doubleValue());
            d.setTva(0); d.setRemise(0); d.setPuAchat(0); d.setPuVente(montantLigne.doubleValue());
            d.setMontantHT(d.getMontant()); d.setMontantTva(0); d.setMontantTTC(d.getMontant());
            d.setRemiseArbiochem(0); d.setRistourneArbiochem(0);
            details[index++]=d;
        }
        Vente vente=new Vente();
        vente.setDesignation(couper("Billets cin\u00E9ma - " + film,255));
        vente.setIdMagasin(MAGASIN_VENTE); vente.setDaty(Utilitaire.dateDuJourSql());
        vente.setDatyPrevu(Utilitaire.dateDuJourSql()); vente.setIdClient(idClient);
        vente.setIdOrigine(idAchat); vente.setRemarque("Facture automatique du module cin\u00E9ma");
        vente.setEstPrevu(2); vente.setFraislivraison(0); vente.setModepaiement("CREDIT");
        vente.setFille(details);
        vente=(Vente)vente.createObject(utilisateur,c);
        vente.setFille(details);
        vente.validerObject(utilisateur,c);
        BigDecimal facture=montantFacture(c,vente.getId());
        if(facture.compareTo(total)!=0)
            throw new Exception("Montant de facture incoh\u00E9rent : attendu " + total + ", obtenu " + facture + ".");
        return vente;
    }

    public ResultatOperation payerAchat(String idAchat,String idCaisse,String idModePaiement,
            BigDecimal montant,String utilisateur,String token) throws Exception {
        if(vide(idAchat)||vide(idCaisse)||vide(idModePaiement)||vide(token))
            throw new Exception("Achat, caisse, mode de paiement et jeton sont obligatoires.");
        montant=argent(montant);
        if(montant.signum()<=0) throw new Exception("Le montant pay\u00E9 doit \u00EAtre positif.");
        try(Connection c=new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                ResultatOperation deja=paiementParToken(c,token);
                if(deja!=null) { c.rollback(); return deja; }
                String idVente,idClient;
                try(PreparedStatement ps=c.prepareStatement(
                        "select idvente,idclient from cinema_achat where id=? and statut='FACTUREE' for update")) {
                    ps.setString(1,idAchat);
                    try(ResultSet rs=ps.executeQuery()) {
                        if(!rs.next()) throw new Exception("Achat factur\u00E9 introuvable.");
                        idVente=rs.getString(1); idClient=rs.getString(2);
                    }
                }
                ResultatOperation r=encaisser(c,idAchat,idVente,idClient,idCaisse,
                        idModePaiement,montant,utilisateur,token);
                c.commit();
                return r;
            } catch(Exception e) { c.rollback(); throw e; }
        }
    }

    private ResultatOperation encaisser(Connection c,String idAchat,String idVente,
            String idClient,String idCaisse,String idModePaiement,BigDecimal montant,
            String utilisateur,String token) throws Exception {
        BigDecimal reste=resteFacture(c,idVente);
        if(montant.compareTo(reste)>0)
            throw new Exception("Le paiement d\u00E9passe le reste \u00E0 payer de " + reste + " Ar.");
        MvtCaisse mvt=new MvtCaisse();
        mvt.setDesignation("Paiement billets cin\u00E9ma " + idAchat);
        mvt.setIdCaisse(idCaisse); mvt.setIdOrigine(idVente); mvt.setIdTiers(idClient);
        mvt.setIdDevise("AR"); mvt.setIdModePaiement(idModePaiement);
        mvt.setDaty(Utilitaire.dateDuJourSql()); mvt.setCredit(montant.doubleValue());
        mvt.setDebit(0); mvt.setTaux(1);
        mvt=(MvtCaisse)mvt.createObject(utilisateur,c);
        mvt.validerObject(utilisateur,c);
        int liaisons;
        try(PreparedStatement ps=c.prepareStatement(
                "select count(*) from liaisonpaiement where id1=? and id2=? and etat=11 and montant=?")) {
            ps.setString(1,mvt.getId()); ps.setString(2,idVente); ps.setBigDecimal(3,montant);
            try(ResultSet rs=ps.executeQuery()) { rs.next(); liaisons=rs.getInt(1); }
        }
        if(liaisons!=1) throw new Exception("La liaison de paiement unique n'a pas \u00E9t\u00E9 cr\u00E9\u00E9e correctement.");
        String idPaiement=prochainId(c,"SEQ_CINEMA_PAY","CPAY");
        try(PreparedStatement ps=c.prepareStatement(
                "insert into cinema_paiement(id,idachat,idmvtcaisse,montant,token_operation,date_paiement) "
              + "values(?,?,?,?,?,systimestamp)")) {
            ps.setString(1,idPaiement); ps.setString(2,idAchat); ps.setString(3,mvt.getId());
            ps.setBigDecimal(4,montant); ps.setString(5,token); ps.executeUpdate();
        }
        BigDecimal nouveauReste=resteFacture(c,idVente);
        ResultatOperation r=new ResultatOperation();
        r.id=idPaiement; r.idVente=idVente; r.idMvtCaisse=mvt.getId();
        r.montant=montant; r.reste=nouveauReste;
        r.paye=montantFacture(c,idVente).subtract(nouveauReste);
        r.message="Paiement " + mvt.getId() + " enregistr\u00E9 une seule fois. Reste : " + nouveauReste + " Ar.";
        return r;
    }

    /** Remise à zéro des opérations cinéma de démonstration, jamais des référentiels. */
    public String reinitialiserDonneesTestCinema() throws Exception {
        try(Connection c=new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                String message=reinitialiserDansTransaction(c);
                c.commit();
                return message;
            } catch(Exception e) { c.rollback(); throw e; }
        }
    }

    private String reinitialiserDansTransaction(Connection c) throws Exception {
        try(Statement s=c.createStatement();ResultSet r=s.executeQuery(
                "select user,sys_context('USERENV','SERVICE_NAME') from dual")) {
            r.next();
            if(!"ARBIOCHEMSTANDARD".equalsIgnoreCase(r.getString(1))
                    || !"xepdb1".equalsIgnoreCase(r.getString(2)))
                throw new Exception("Remise à zéro autorisée uniquement sur ARBIOCHEMSTANDARD/xepdb1.");
        }
        try(Statement s=c.createStatement();ResultSet r=s.executeQuery(
                "select id from cinema_seance for update")) { while(r.next()) { /* sérialise les ventes */ } }
        final String ventes="(select idvente from cinema_achat where idvente is not null)";
        final String paiements="(select idmvtcaisse from cinema_paiement)";
        final String mouvements="(select id from mouvementcaisse where idorigine in "+ventes+")";
        final String ecritures="(select id from compta_ecriture where idobjet in "
                +ventes+" or idobjet in "+mouvements+")";
        final String lettrages="(select distinct lettrage from compta_sous_ecriture "
                +"where idmere in "+ecritures+" and lettrage is not null)";
        if(compter(c,"select count(*) from mouvementcaisse where idorigine in "+ventes
                +" and id not in "+paiements)>0
                || compter(c,"select count(*) from liaisonpaiement where id2 in "+ventes
                +" and id1 not in "+paiements)>0
                || compter(c,"select count(*) from liaisonpaiement where id1 in "+paiements
                +" and id2 not in "+ventes)>0)
            throw new Exception("Une facture cinéma possède un paiement externe : remise à zéro refusée.");
        if(compter(c,"select count(*) from compta_sous_ecriture where lettrage in "
                +lettrages+" and idmere not in "+ecritures)>0)
            throw new Exception("Un lettrage cinéma est partagé : remise à zéro refusée.");
        int reservations=compter(c,"select count(*) from cinema_reservation");
        int factures=compter(c,"select count(*) from cinema_achat where idvente is not null");
        List<String> idsVentes=new ArrayList<String>();
        try(Statement s=c.createStatement();ResultSet r=s.executeQuery("select idvente from cinema_achat where idvente is not null")) {
            while(r.next()) idsVentes.add(r.getString(1));
        }
        List<String> idsLettrages=new ArrayList<String>();
        try(Statement s=c.createStatement();ResultSet r=s.executeQuery("select id from compta_lettrage where id in "+lettrages)) {
            while(r.next()) idsLettrages.add(r.getString(1));
        }
        executerReset(c,"delete from liaisonpaiement where id2 in "+ventes);
        executerReset(c,"delete from mvtcaisseprevision where id1 in "+mouvements);
        executerReset(c,"delete from compta_sous_ecriture where idmere in "+ecritures);
        try(PreparedStatement p=c.prepareStatement("delete from compta_lettrage where id=?")) {
            for(String id:idsLettrages) { p.setString(1,id); p.executeUpdate(); }
        }
        executerReset(c,"delete from compta_ecriture where id in "+ecritures);
        executerReset(c,"delete from cinema_paiement");
        executerReset(c,"delete from cinema_billet");
        executerReset(c,"delete from cinema_reservation");
        executerReset(c,"delete from mouvementcaisse where id in "+mouvements);
        executerReset(c,"delete from vente_details where idvente in "+ventes);
        executerReset(c,"delete from cinema_achat");
        try(PreparedStatement p=c.prepareStatement("delete from vente where id=?")) {
            for(String id:idsVentes) { p.setString(1,id); p.executeUpdate(); }
        }
        return "Données cinéma réinitialisées : "+reservations+" réservation(s) et "
                +factures+" facture(s) supprimées. Films, salles, tarifs et séances conservés.";
    }

    private int compter(Connection c,String sql) throws Exception {
        try(Statement s=c.createStatement();ResultSet r=s.executeQuery(sql)) { r.next();return r.getInt(1); }
    }

    private void executerReset(Connection c,String sql) throws Exception {
        try(Statement s=c.createStatement()) { s.executeUpdate(sql); }
    }

    public List<ReservationInfo> listerReservations() throws Exception {
        List<ReservationInfo> r=new ArrayList<ReservationInfo>();
        String sql="select cr.id,cr.idseance,f.titre,sa.nom,cr.idclient,c.nom,cr.date_reservation," 
                + "cr.statut,s.date_debut,listagg(p.code,', ') within group(order by rg.ordre_affichage,p.numero),"
                + "nvl(sum(b.prix_applique),0),nvl(sum(td.prix),0) "
                + "from cinema_reservation cr join cinema_seance s on s.id=cr.idseance "
                + "join cinema_film f on f.id=s.idfilm join cinema_salle sa on sa.id=s.idsalle "
                + "join client c on c.id=cr.idclient left join cinema_billet b on b.idreservation=cr.id "
                + "left join cinema_place p on p.id=b.idplace left join cinema_rangee rg on rg.id=p.idrangee "
                + "left join cinema_tarif_date td on td.idfilm=s.idfilm and td.idrangee=rg.id "
                + "and td.date_effet=(select max(td2.date_effet) from cinema_tarif_date td2 "
                + "where td2.idfilm=s.idfilm and td2.idrangee=rg.id and td2.date_effet<=s.date_debut) "
                + "group by cr.id,cr.idseance,f.titre,sa.nom,cr.idclient,c.nom,cr.date_reservation," 
                + "cr.statut,s.date_debut order by cr.date_reservation desc";
        try(Connection c=new UtilDB().GetConn();Statement st=c.createStatement();ResultSet rs=st.executeQuery(sql)) {
            while(rs.next()) { ReservationInfo x=new ReservationInfo();
                x.id=rs.getString(1);x.idSeance=rs.getString(2);x.film=rs.getString(3);x.salle=rs.getString(4);
                x.idClient=rs.getString(5);x.client=rs.getString(6);x.dateReservation=rs.getTimestamp(7);
                x.statut=rs.getString(8);x.debut=rs.getTimestamp(9);x.places=rs.getString(10);
                x.montantReserve=argent(rs.getBigDecimal(11));
                x.montantActuel=argent(rs.getBigDecimal(12));r.add(x); }
        }
        return r;
    }

    public List<AchatInfo> listerAchats() throws Exception {
        List<AchatInfo> r=new ArrayList<AchatInfo>();
        String sql="select a.id,a.idseance,f.titre,a.idclient,c.nom,a.idvente,a.date_achat,a.montant,a.statut," 
                + "nvl(v.montantpaye,0),nvl(v.montantreste,a.montant)," 
                + "listagg(p.code,', ') within group(order by rg.ordre_affichage,p.numero),max(cp.idmvtcaisse) "
                + "from cinema_achat a join cinema_seance s on s.id=a.idseance join cinema_film f on f.id=s.idfilm "
                + "join client c on c.id=a.idclient left join vente_cpl v on v.id=a.idvente "
                + "left join cinema_billet b on b.idachat=a.id left join cinema_place p on p.id=b.idplace "
                + "left join cinema_rangee rg on rg.id=p.idrangee "
                + "left join (select idachat,max(idmvtcaisse) idmvtcaisse from cinema_paiement group by idachat) cp on cp.idachat=a.id "
                + "group by a.id,a.idseance,f.titre,a.idclient,c.nom,a.idvente,a.date_achat,a.montant,a.statut," 
                + "v.montantpaye,v.montantreste order by a.date_achat desc";
        try(Connection c=new UtilDB().GetConn();Statement st=c.createStatement();ResultSet rs=st.executeQuery(sql)) {
            while(rs.next()) { AchatInfo x=new AchatInfo();x.id=rs.getString(1);x.idSeance=rs.getString(2);
                x.film=rs.getString(3);x.idClient=rs.getString(4);x.client=rs.getString(5);x.idVente=rs.getString(6);
                x.dateAchat=rs.getTimestamp(7);x.montant=argent(rs.getBigDecimal(8));x.statut=rs.getString(9);
                x.paye=argent(rs.getBigDecimal(10));x.reste=argent(rs.getBigDecimal(11));x.places=rs.getString(12);
                x.idMvtCaisse=rs.getString(13);r.add(x); }
        }
        return r;
    }

    public String creerFilm(String titre,int duree,String description) throws Exception {
        return creerFilm(titre, duree, description, null, null, null);
    }

    public String creerFilm(String titre,int duree,String description,String realisateur,
            String genre,String classification) throws Exception {
        if(vide(titre)||duree<=0) throw new Exception("Titre et dur\u00E9e positive obligatoires.");
        try(Connection c=new UtilDB().GetConn()) {
            String id=prochainId(c,"SEQ_CINEMA_FILM","FILM");
            try(PreparedStatement ps=c.prepareStatement(
                    "insert into cinema_film(id,titre,duree_minutes,description,realisateur,genre," 
                  + "classification,etat) values(?,?,?,?,?,?,?,1)")) {
                ps.setString(1,id);ps.setString(2,titre.trim());ps.setInt(3,duree);
                ps.setString(4,description);ps.setString(5,realisateur);
                ps.setString(6,genre);ps.setString(7,classification);ps.executeUpdate();
            }
            return id;
        }
    }

    public String creerSalle(String nom,String codesRangees,int placesParRangee) throws Exception {
        if(vide(nom)||vide(codesRangees)||placesParRangee<=0||placesParRangee>30)
            throw new Exception("Nom, rang\u00E9es et nombre de places (1 \u00E0 30) obligatoires.");
        String[] codes=codesRangees.toUpperCase().replace(" ","").split(",");
        if(codes.length>26) throw new Exception("Une salle peut contenir au maximum 26 rang\u00E9es.");
        Set<String> uniques=new LinkedHashSet<String>();
        for(String code:codes) {
            if(!code.matches("[A-Z]")) throw new Exception("Chaque rang\u00E9e doit porter une lettre de A \u00E0 Z.");
            if(!uniques.add(code)) throw new Exception("Rang\u00E9e en double : "+code);
        }
        try(Connection c=new UtilDB().GetConn()) {c.setAutoCommit(false);try {
            String idSalle=prochainId(c,"SEQ_CINEMA_SALLE","SALLE");
            try(PreparedStatement ps=c.prepareStatement("insert into cinema_salle(id,nom,etat) values(?,?,1)")) {
                ps.setString(1,idSalle);ps.setString(2,nom.trim());ps.executeUpdate(); }
            int ordre=0;
            for(String code:uniques) { String idRangee=prochainId(c,"SEQ_CINEMA_RANGEE","RNG");
                try(PreparedStatement ps=c.prepareStatement(
                        "insert into cinema_rangee(id,idsalle,code,ordre_affichage,etat) values(?,?,?,?,1)")) {
                    ps.setString(1,idRangee);ps.setString(2,idSalle);ps.setString(3,code);ps.setInt(4,++ordre);ps.executeUpdate(); }
                for(int n=1;n<=placesParRangee;n++) try(PreparedStatement ps=c.prepareStatement(
                        "insert into cinema_place(id,idrangee,numero,code,etat) values(?,?,?,?,1)")) {
                    ps.setString(1,prochainId(c,"SEQ_CINEMA_PLACE","PLC"));ps.setString(2,idRangee);
                    ps.setInt(3,n);ps.setString(4,code+n);ps.executeUpdate(); }
            }
            c.commit();return idSalle;
        }catch(Exception e){c.rollback();throw e;}}
    }

    public String creerSalle(String nom, int nombreRangees, int placesParRangee) throws Exception {
        if (nombreRangees < 1 || nombreRangees > 26)
            throw new Exception("Le nombre de rang\u00E9es doit \u00EAtre compris entre 1 et 26.");
        StringBuilder codes = new StringBuilder();
        for (int i = 0; i < nombreRangees; i++) {
            if (i > 0) codes.append(',');
            codes.append((char)('A' + i));
        }
        return creerSalle(nom, codes.toString(), placesParRangee);
    }

    public String creerSeance(String idFilm,String idSalle,Timestamp debut) throws Exception {
        if(vide(idFilm)||vide(idSalle)||debut==null) throw new Exception("Film, salle et d\u00E9but obligatoires.");
        try(Connection c=new UtilDB().GetConn()){c.setAutoCommit(false);try{
            try(PreparedStatement ps=c.prepareStatement(
                    "select id from cinema_salle where id=? and etat=1 for update")) {
                ps.setString(1,idSalle);
                try(ResultSet rs=ps.executeQuery()) {
                    if(!rs.next()) throw new Exception("Salle active introuvable.");
                }
            }
            int duree;
            try(PreparedStatement ps=c.prepareStatement("select duree_minutes from cinema_film where id=? and etat=1")) {
                ps.setString(1,idFilm);try(ResultSet rs=ps.executeQuery()){if(!rs.next())throw new Exception("Film introuvable.");duree=rs.getInt(1);}}
            Timestamp fin=Timestamp.valueOf(debut.toLocalDateTime().plusMinutes(duree));
            try(PreparedStatement ps=c.prepareStatement("select count(*) from cinema_seance where idsalle=? "
                    + "and statut='PROGRAMMEE' and date_debut<? and date_fin>?")) {
                ps.setString(1,idSalle);ps.setTimestamp(2,fin);ps.setTimestamp(3,debut);
                try(ResultSet rs=ps.executeQuery()){rs.next();if(rs.getInt(1)>0)throw new Exception("La salle est d\u00E9j\u00E0 occup\u00E9e sur ce cr\u00E9neau.");}}
            String id=prochainId(c,"SEQ_CINEMA_SEANCE","SEANCE");
            try(PreparedStatement ps=c.prepareStatement("insert into cinema_seance(id,idfilm,idsalle,date_debut," 
                    + "date_fin,statut,etat) values(?,?,?,?,?,'PROGRAMMEE',1)")) {
                ps.setString(1,id);ps.setString(2,idFilm);ps.setString(3,idSalle);ps.setTimestamp(4,debut);ps.setTimestamp(5,fin);ps.executeUpdate();}
            c.commit();return id;
        }catch(Exception e){c.rollback();throw e;}}
    }

    public void definirTarif(String idFilm,String idRangee,BigDecimal prix) throws Exception {
        prix=argent(prix);if(vide(idFilm)||vide(idRangee)||prix.signum()<0)throw new Exception("Tarif invalide.");
        try(Connection c=new UtilDB().GetConn()) {c.setAutoCommit(false);try {
            int n;try(PreparedStatement ps=c.prepareStatement(
                    "update cinema_tarif set prix=?,etat=1 where idfilm=? and idrangee=?")) {
                ps.setBigDecimal(1,prix);ps.setString(2,idFilm);ps.setString(3,idRangee);n=ps.executeUpdate();}
            if(n==0)try(PreparedStatement ps=c.prepareStatement(
                    "insert into cinema_tarif(id,idfilm,idrangee,prix,etat) values(?,?,?,?,1)")) {
                ps.setString(1,prochainId(c,"SEQ_CINEMA_TARIF","TAR"));ps.setString(2,idFilm);
                ps.setString(3,idRangee);ps.setBigDecimal(4,prix);ps.executeUpdate();}
            enregistrerTarifDate(c,idFilm,idRangee,prix,
                    new Timestamp(System.currentTimeMillis()));
            c.commit();
        }catch(Exception e){c.rollback();throw e;}}
    }

    public void definirTarifsSalle(String idFilm, String idSalle,
            Map<String,BigDecimal> prixParRangee) throws Exception {
        definirTarifsSalle(idFilm,idSalle,prixParRangee,
                new Timestamp(System.currentTimeMillis()));
    }

    public void definirTarifsSalle(String idFilm, String idSalle,
            Map<String,BigDecimal> prixParRangee, Timestamp dateEffet) throws Exception {
        if (vide(idFilm) || vide(idSalle) || prixParRangee == null || prixParRangee.isEmpty())
            throw new Exception("Film, salle et tarifs par rang\u00E9e obligatoires.");
        if (dateEffet == null) throw new Exception("Date d'application obligatoire.");
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                try (PreparedStatement ps = c.prepareStatement(
                        "select id from cinema_salle where id=? and etat=1 for update")) {
                    ps.setString(1, idSalle);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new Exception("Salle active introuvable.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "select id from cinema_film where id=? and etat=1")) {
                    ps.setString(1, idFilm);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new Exception("Film actif introuvable.");
                    }
                }
                Set<String> attendues = new LinkedHashSet<String>();
                try (PreparedStatement ps = c.prepareStatement(
                        "select r.id from cinema_rangee r join cinema_salle s on s.id=r.idsalle "
                      + "where s.id=? and s.etat=1 and r.etat=1 order by r.id for update of r.id")) {
                    ps.setString(1, idSalle);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) attendues.add(rs.getString(1));
                    }
                }
                if (attendues.isEmpty() || !attendues.equals(prixParRangee.keySet()))
                    throw new Exception("Toutes les rang\u00E9es de la salle doivent avoir un tarif, sans rang\u00E9e \u00E9trang\u00E8re.");
                for (String idRangee : attendues) {
                    BigDecimal prix = prixParRangee.get(idRangee);
                    if (prix == null || prix.signum() < 0)
                        throw new Exception("Prix invalide pour la rang\u00E9e " + idRangee + ".");
                    int n;
                    try (PreparedStatement ps = c.prepareStatement(
                            "update cinema_tarif set prix=?,etat=1 where idfilm=? and idrangee=?")) {
                        ps.setBigDecimal(1, argent(prix)); ps.setString(2, idFilm);
                        ps.setString(3, idRangee); n = ps.executeUpdate();
                    }
                    if (n == 0) try (PreparedStatement ps = c.prepareStatement(
                            "insert into cinema_tarif(id,idfilm,idrangee,prix,etat) values(?,?,?,?,1)")) {
                        ps.setString(1, prochainId(c,"SEQ_CINEMA_TARIF","TAR"));
                        ps.setString(2, idFilm); ps.setString(3, idRangee);
                        ps.setBigDecimal(4, argent(prix)); ps.executeUpdate();
                    }
                    enregistrerTarifDate(c,idFilm,idRangee,argent(prix),dateEffet);
                }
                c.commit();
            } catch (Exception e) { c.rollback(); throw e; }
        }
    }

    private void enregistrerTarifDate(Connection c, String idFilm, String idRangee,
            BigDecimal prix, Timestamp dateEffet) throws SQLException {
        // Un changement prend effet au debut du jour choisi, pour toutes les seances suivantes.
        Timestamp jour = Timestamp.valueOf(dateEffet.toLocalDateTime().toLocalDate().atStartOfDay());
        try (PreparedStatement ps = c.prepareStatement(
                "merge into cinema_tarif_date d using (select ? idfilm,? idrangee,? date_effet from dual) s "
              + "on (d.idfilm=s.idfilm and d.idrangee=s.idrangee and d.date_effet=s.date_effet) "
              + "when matched then update set d.prix=? "
              + "when not matched then insert (idfilm,idrangee,date_effet,prix) "
              + "values(s.idfilm,s.idrangee,s.date_effet,?)")) {
            ps.setString(1,idFilm); ps.setString(2,idRangee); ps.setTimestamp(3,jour);
            ps.setBigDecimal(4,prix); ps.setBigDecimal(5,prix); ps.executeUpdate();
        }
    }

    public void annulerSeance(String idSeance) throws Exception {
        if (vide(idSeance)) throw new Exception("S\u00E9ance obligatoire.");
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                String statut;
                try (PreparedStatement ps = c.prepareStatement(
                        "select statut from cinema_seance where id=? and etat=1 for update")) {
                    ps.setString(1, idSeance);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new Exception("S\u00E9ance introuvable.");
                        statut = rs.getString(1);
                    }
                }
                if (!"PROGRAMMEE".equals(statut))
                    throw new Exception("Seule une s\u00E9ance programm\u00E9e peut \u00EAtre annul\u00E9e.");
                try (PreparedStatement ps = c.prepareStatement(
                        "select count(*) from cinema_achat where idseance=?")) {
                    ps.setString(1, idSeance);
                    try (ResultSet rs = ps.executeQuery()) {
                        rs.next(); if (rs.getInt(1) > 0)
                            throw new Exception("Impossible d'annuler : des billets ont d\u00E9j\u00E0 \u00E9t\u00E9 vendus.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "select count(*) from cinema_reservation where idseance=? and statut='ACTIVE'")) {
                    ps.setString(1, idSeance);
                    try (ResultSet rs = ps.executeQuery()) {
                        rs.next(); if (rs.getInt(1) > 0)
                            throw new Exception("Annulez d'abord les r\u00E9servations actives de cette s\u00E9ance.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "update cinema_seance set statut='ANNULEE' where id=?")) {
                    ps.setString(1, idSeance); ps.executeUpdate();
                }
                c.commit();
            } catch (Exception e) { c.rollback(); throw e; }
        }
    }

    public void retirerSalle(String idSalle) throws Exception {
        if (vide(idSalle)) throw new Exception("Salle obligatoire.");
        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                try (PreparedStatement ps = c.prepareStatement(
                        "select id from cinema_salle where id=? and etat=1 for update")) {
                    ps.setString(1, idSalle);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new Exception("Salle active introuvable.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "select count(*) from cinema_seance where idsalle=? and statut<>'ANNULEE'")) {
                    ps.setString(1, idSalle);
                    try (ResultSet rs = ps.executeQuery()) {
                        rs.next(); if (rs.getInt(1) > 0)
                            throw new Exception("Annulez d'abord les s\u00E9ances programm\u00E9es de cette salle.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "select count(*) from cinema_seance s where s.idsalle=? and "
                      + "(exists(select 1 from cinema_achat a where a.idseance=s.id) "
                      + "or exists(select 1 from cinema_reservation r where r.idseance=s.id))")) {
                    ps.setString(1, idSalle);
                    try (ResultSet rs = ps.executeQuery()) {
                        rs.next(); if (rs.getInt(1) > 0)
                            throw new Exception("Salle conserv\u00E9e : un historique de r\u00E9servation ou de vente existe.");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "update cinema_salle set etat=0 where id=?")) {
                    ps.setString(1, idSalle); ps.executeUpdate();
                }
                c.commit();
            } catch (Exception e) { c.rollback(); throw e; }
        }
    }

    private void appliquerRemises(Connection c,List<PlaceVerrouillee> places) throws Exception {
        if(places.isEmpty())return;
        List<RemiseInfo> regles=listerRemisesSalle(c,places.get(0).idSalle);
        Collections.sort(regles,new java.util.Comparator<RemiseInfo>(){
            public int compare(RemiseInfo a,RemiseInfo b){
                int n=b.valeur.compareTo(a.valeur);
                return n!=0?n:a.id.compareTo(b.id);
            }
        });
        Set<String> dejaRemises=new LinkedHashSet<String>();
        for(RemiseInfo r:regles){
            int nombreSource=0;
            List<PlaceVerrouillee> cibles=new ArrayList<PlaceVerrouillee>();
            for(PlaceVerrouillee p:places){
                if(r.categorieReservee.equals(p.idRangee))nombreSource++;
                if(r.categorieRemise.equals(p.idRangee)&&!dejaRemises.contains(p.id))cibles.add(p);
            }
            Collections.sort(cibles,new java.util.Comparator<PlaceVerrouillee>(){
                public int compare(PlaceVerrouillee a,PlaceVerrouillee b){
                    int n=Integer.compare(a.numero,b.numero);
                    return n!=0?n:a.id.compareTo(b.id);
                }
            });
            int autorise=Math.min(cibles.size(),(nombreSource/r.nombrePlace)*r.nombrePlaceRemise);
            for(int i=0;i<autorise;i++){
                PlaceVerrouillee p=cibles.get(i);
                p.prix=argent(p.prixActuel.multiply(BigDecimal.valueOf(100).subtract(r.valeur))
                        .divide(BigDecimal.valueOf(100),2,BigDecimal.ROUND_HALF_UP));
                dejaRemises.add(p.id);
            }
        }
    }

    private List<PlaceVerrouillee> verrouillerEtTarifer(Connection c,String idSeance,
            String[] idsPlaces) throws Exception {
        try (PreparedStatement ps = c.prepareStatement(
                "select id from cinema_seance where id=? and statut='PROGRAMMEE' and etat=1 for update")) {
            ps.setString(1, idSeance);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("La s\u00E9ance n'est plus programm\u00E9e.");
            }
        }
        List<String> ids=nettoyerPlaces(idsPlaces);String in=placeholders(ids.size());
        String sql="select p.id,p.code,r.id,r.code,r.ordre_affichage,p.numero," 
                + "(select td.prix from cinema_tarif_date td where td.idfilm=s.idfilm and td.idrangee=r.id "
                + "and td.date_effet<=s.date_debut and td.date_effet=(select max(td2.date_effet) "
                + "from cinema_tarif_date td2 where td2.idfilm=td.idfilm and td2.idrangee=td.idrangee "
                + "and td2.date_effet<=s.date_debut))," 
                + "s.idfilm,f.titre,s.idsalle,s.date_debut from cinema_seance s join cinema_film f on f.id=s.idfilm "
                + "join cinema_rangee r on r.idsalle=s.idsalle and r.etat=1 "
                + "join cinema_place p on p.idrangee=r.id and p.etat=1 "
                + "where s.id=? and s.statut='PROGRAMMEE' and p.id in ("+in+") order by p.id for update of p.id";
        List<PlaceVerrouillee> resultat=new ArrayList<PlaceVerrouillee>();
        try(PreparedStatement ps=c.prepareStatement(sql)){int i=1;ps.setString(i++,idSeance);for(String id:ids)ps.setString(i++,id);
            try(ResultSet rs=ps.executeQuery()){while(rs.next()){PlaceVerrouillee p=new PlaceVerrouillee();
                p.id=rs.getString(1);p.code=rs.getString(2);p.idRangee=rs.getString(3);p.rangee=rs.getString(4);
                p.ordre=rs.getInt(5);p.numero=rs.getInt(6);
                p.prixActuel=rs.getBigDecimal(7);
                p.prix=argent(p.prixActuel);p.idFilm=rs.getString(8);
                p.film=rs.getString(9);p.idSalle=rs.getString(10);resultat.add(p);}}
        }
        if(resultat.size()!=ids.size())throw new Exception("Une place ou la s\u00E9ance est introuvable ou inactive.");
        Map<String,PlaceVerrouillee> parId=new LinkedHashMap<String,PlaceVerrouillee>();for(PlaceVerrouillee p:resultat)parId.put(p.id,p);
        String occ="select b.id,b.idplace,b.statut,b.idreservation,r.idclient,b.prix_applique from cinema_billet b "
                + "left join cinema_reservation r on r.id=b.idreservation where b.idseance=? "
                + "and b.idplace in ("+in+") and b.statut in ('RESERVEE','VENDUE')";
        try(PreparedStatement ps=c.prepareStatement(occ)){int i=1;ps.setString(i++,idSeance);for(String id:ids)ps.setString(i++,id);
            try(ResultSet rs=ps.executeQuery()){while(rs.next()){PlaceVerrouillee p=parId.get(rs.getString(2));
                p.idBillet=rs.getString(1);p.statut=rs.getString(3);p.idReservation=rs.getString(4);
                p.reservationClient=rs.getString(5);
                if(RESERVEE.equals(p.statut)) p.prix=argent(rs.getBigDecimal(6));}}
        }
        for(PlaceVerrouillee p:resultat)
            if(DISPONIBLE.equals(p.statut) && p.prixActuel==null)
                throw new Exception("Tarif absent pour la rang\u00E9e "+p.rangee+".");
        return resultat;
    }

    private List<String> nettoyerPlaces(String[] values) throws Exception {
        if(values==null||values.length==0)throw new Exception("S\u00E9lectionnez au moins une place.");
        Set<String>s=new LinkedHashSet<String>();for(String v:values)if(!vide(v))s.add(v.trim());
        if(s.isEmpty()||s.size()>50)throw new Exception("S\u00E9lection de places invalide.");
        List<String> r=new ArrayList<String>(s);Collections.sort(r);return r;
    }

    private void verifierEntree(String seance,String client,String[] places,String token)throws Exception{
        if(vide(seance)||vide(client)||vide(token))throw new Exception("S\u00E9ance, client et jeton obligatoires.");nettoyerPlaces(places);
    }

    private ResultatOperation reservationParToken(Connection c,String token)throws Exception{
        try(PreparedStatement ps=c.prepareStatement("select id from cinema_reservation where token_operation=?")){ps.setString(1,token);
            try(ResultSet rs=ps.executeQuery()){if(!rs.next())return null;ResultatOperation r=new ResultatOperation();r.id=rs.getString(1);r.message="R\u00E9servation d\u00E9j\u00E0 enregistr\u00E9e : "+r.id;return r;}}
    }
    private ResultatOperation achatParToken(Connection c,String token)throws Exception{
        try(PreparedStatement ps=c.prepareStatement("select a.id,a.idvente,a.montant,max(p.idmvtcaisse) "
                + "from cinema_achat a left join cinema_paiement p on p.idachat=a.id "
                + "where a.token_operation=? group by a.id,a.idvente,a.montant")){ps.setString(1,token);
            try(ResultSet rs=ps.executeQuery()){if(!rs.next())return null;
                ResultatOperation r=new ResultatOperation();r.id=rs.getString(1);
                r.idVente=rs.getString(2);r.montant=argent(rs.getBigDecimal(3));
                r.idMvtCaisse=rs.getString(4);
                if(r.idVente!=null){r.reste=resteFacture(c,r.idVente);r.paye=r.montant.subtract(r.reste);}
                r.message="Achat d\u00E9j\u00E0 enregistr\u00E9 : "+r.id;
                return r;}}
    }
    private ResultatOperation paiementParToken(Connection c,String token)throws Exception{
        try(PreparedStatement ps=c.prepareStatement("select p.id,a.idvente,p.idmvtcaisse,p.montant from cinema_paiement p "
                + "join cinema_achat a on a.id=p.idachat where p.token_operation=?")){ps.setString(1,token);
            try(ResultSet rs=ps.executeQuery()){if(!rs.next())return null;ResultatOperation r=new ResultatOperation();r.id=rs.getString(1);r.idVente=rs.getString(2);r.idMvtCaisse=rs.getString(3);r.montant=argent(rs.getBigDecimal(4));r.message="Paiement d\u00E9j\u00E0 enregistr\u00E9 : "+r.idMvtCaisse;return r;}}
    }

    private BigDecimal montantFacture(Connection c,String id)throws Exception{return valeurFacture(c,id,"montantttc");}
    private BigDecimal resteFacture(Connection c,String id)throws Exception{return valeurFacture(c,id,"montantreste");}
    private BigDecimal valeurFacture(Connection c,String id,String colonne)throws Exception{
        try(PreparedStatement ps=c.prepareStatement("select "+colonne+" from vente_cpl where id=?")){ps.setString(1,id);
            try(ResultSet rs=ps.executeQuery()){if(!rs.next())throw new Exception("Facture introuvable : "+id);return argent(rs.getBigDecimal(1));}}
    }
    private String prochainId(Connection c,String sequence,String prefix)throws Exception{
        try(Statement s=c.createStatement();ResultSet rs=s.executeQuery("select "+sequence+".nextval from dual")){rs.next();return prefix+String.format("%06d",rs.getLong(1));}
    }
    private String placeholders(int n){StringBuilder b=new StringBuilder();for(int i=0;i<n;i++){if(i>0)b.append(',');b.append('?');}return b.toString();}
    private Exception disponibilite(Exception e){if(e instanceof SQLException&&((SQLException)e).getErrorCode()==1)return new Exception("Une place vient d'\u00EAtre attribu\u00E9e par un autre utilisateur. Rechargez le plan.",e);return e;}
    private static BigDecimal argent(BigDecimal v){return v==null?BigDecimal.ZERO:v.setScale(2,BigDecimal.ROUND_HALF_UP);}
    private static boolean vide(String v){return v==null||v.trim().isEmpty();}
    private static String couper(String v,int max){return v==null?null:(v.length()>max?v.substring(0,max):v);}
}
