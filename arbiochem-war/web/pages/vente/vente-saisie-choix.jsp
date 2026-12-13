<%@ page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.PreparedStatement" %>
<%@ page import="java.sql.ResultSet" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="com.google.gson.Gson" %>
<%@ page import="utilitaire.UtilDB" %>
<%
    if (session.getAttribute("u") == null) {
        response.setStatus(401);
        out.print("[]");
        return;
    }

    String type = request.getParameter("type");
    String recherche = request.getParameter("q");
    if (recherche == null) recherche = "";
    recherche = recherche.trim();
    if (recherche.length() > 80) recherche = recherche.substring(0, 80);
    String motif = "%" + recherche.toLowerCase() + "%";
    String client = request.getParameter("client");
    boolean tous = "1".equals(request.getParameter("all"));
    int limite = tous ? 1000 : 50;
    List<Map<String, Object>> choix = new ArrayList<Map<String, Object>>();

    try (Connection connexion = new UtilDB().GetConn()) {
        String sql;
        if ("client".equals(type)) {
            sql = "SELECT ID,NOM,ECHEANCE,TAXE FROM ("
                + "SELECT ID,NOM,ECHEANCE,TAXE FROM CLIENT_ACTIF "
                + "WHERE LOWER(ID) LIKE ? OR LOWER(NOM) LIKE ? ORDER BY NOM) "
                + "WHERE ROWNUM <= " + limite;
        } else if ("produit".equals(type)) {
            if (client == null || !client.matches("[A-Za-z0-9_-]+")) {
                out.print("[]");
                return;
            }
            sql = "SELECT ID,LIBELLE,PRIXUNITAIRE,COMPTE_VENTE,IDUNITE,IDUNITELIB,TVA,CALORIE "
                + "FROM (SELECT ID,LIBELLE,PRIXUNITAIRE,COMPTE_VENTE,IDUNITE,IDUNITELIB,TVA,CALORIE "
                + "FROM AS_INGREDIENT_VENTE_LIB WHERE IDTYPECLIENT = "
                + "(SELECT IDTYPECLIENT FROM CLIENT_ACTIF WHERE ID = ?) "
                + "AND (LOWER(ID) LIKE ? OR LOWER(LIBELLE) LIKE ?) ORDER BY LIBELLE) "
                + "WHERE ROWNUM <= " + limite;
        } else if ("prevision".equals(type)) {
            sql = "SELECT ID,DESIGNATION FROM (SELECT ID,DESIGNATION FROM PREVISION "
                + "WHERE LOWER(ID) LIKE ? OR LOWER(DESIGNATION) LIKE ? ORDER BY ID DESC) "
                + "WHERE ROWNUM <= " + limite;
        } else if ("compte".equals(type)) {
            if (client == null || !client.matches("[A-Za-z0-9_-]+")) {
                out.print("[]");
                return;
            }
            sql = "SELECT COMPTE,LIBELLE FROM ("
                + "SELECT DISTINCT P.COMPTE_VENTE COMPTE,C.LIBELLE "
                + "FROM AS_INGREDIENT_VENTE_LIB P LEFT JOIN COMPTA_COMPTE C "
                + "ON C.COMPTE=P.COMPTE_VENTE "
                + "WHERE P.IDTYPECLIENT=(SELECT IDTYPECLIENT FROM CLIENT_ACTIF WHERE ID=?) "
                + "AND P.COMPTE_VENTE IS NOT NULL "
                + "AND (LOWER(P.COMPTE_VENTE) LIKE ? OR LOWER(C.LIBELLE) LIKE ?) "
                + "ORDER BY P.COMPTE_VENTE) WHERE ROWNUM <= " + limite;
        } else {
            response.setStatus(400);
            out.print("[]");
            return;
        }

        try (PreparedStatement requete = connexion.prepareStatement(sql)) {
            int index = 1;
            if ("produit".equals(type) || "compte".equals(type)) {
                requete.setString(index++, client);
            }
            requete.setString(index++, motif);
            requete.setString(index, motif);
            try (ResultSet lignes = requete.executeQuery()) {
                while (lignes.next()) {
                    Map<String, Object> ligne = new LinkedHashMap<String, Object>();
                    if ("client".equals(type)) {
                        String id = lignes.getString("ID");
                        ligne.put("id", id);
                        ligne.put("text", id + " — " + lignes.getString("NOM"));
                        ligne.put("echeance", lignes.getBigDecimal("ECHEANCE"));
                        ligne.put("taxe", lignes.getBigDecimal("TAXE"));
                    } else if ("produit".equals(type)) {
                        String id = lignes.getString("ID");
                        ligne.put("id", id);
                        ligne.put("text", id + " — " + lignes.getString("LIBELLE")
                            + " — " + lignes.getBigDecimal("PRIXUNITAIRE") + " Ar");
                        ligne.put("designation", lignes.getString("LIBELLE"));
                        ligne.put("pu", lignes.getBigDecimal("PRIXUNITAIRE"));
                        ligne.put("compte", lignes.getString("COMPTE_VENTE"));
                        ligne.put("unite", lignes.getString("IDUNITE"));
                        ligne.put("unitelib", lignes.getString("IDUNITELIB"));
                        ligne.put("tva", lignes.getBigDecimal("TVA"));
                        ligne.put("calorie", lignes.getBigDecimal("CALORIE"));
                    } else if ("prevision".equals(type)) {
                        String id = lignes.getString("ID");
                        ligne.put("id", id);
                        ligne.put("text", id + " — " + lignes.getString("DESIGNATION"));
                    } else {
                        String compte = lignes.getString("COMPTE");
                        ligne.put("id", compte);
                        ligne.put("text", compte + " — " + lignes.getString("LIBELLE"));
                    }
                    choix.add(ligne);
                }
            }
        }
    }
    out.print(new Gson().toJson(choix));
%>
