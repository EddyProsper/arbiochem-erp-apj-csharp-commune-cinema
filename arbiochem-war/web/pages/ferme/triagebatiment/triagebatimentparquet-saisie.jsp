<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.*,ferme.triageBatiment.*,ferme.placementcompartiment.PlacementCompartimentLib,ferme.configuration.*,bean.TypeObjet" %>
<%
    try {
        TriageBatimentParquet triage = new TriageBatimentParquet();
        TriageBatimentParquetDetail detail = new TriageBatimentParquetDetail();
        int nombreLignes = 10;
        PageInsertMultiple pageInsert = new PageInsertMultiple(
            triage, detail, request, nombreLignes, (user.UserEJB) session.getValue("u")
        );
        pageInsert.setLien((String) session.getValue("lien"));
        pageInsert.setTitre("Tri des poussins par sexe et sant&eacute;");

        Liste placement = new Liste("idPlacement", new PlacementCompartimentLib(), "id", "id");
        Liste batimentSource = new Liste("idBatimentSource", new Batiment(), "nomBatiment", "id");
        Liste parquetSource = new Liste("idParquetSource", new ParquetBatiment(), "val", "id");
        batimentSource.setDeroulanteDependante(parquetSource, "idbatiment", "onchange");
        pageInsert.getFormu().changerEnChamp(new Liste[]{placement, batimentSource, parquetSource});

        String idPlacement = request.getParameter("idPlacement");
        if (idPlacement != null && !idPlacement.isEmpty()) {
            pageInsert.getFormu().getChamp("idPlacement").setDefaut(idPlacement);
            pageInsert.getFormu().getChamp("idPlacement").setAutre("readonly");
        }
        pageInsert.getFormu().getChamp("idlot").setVisible(false);
        pageInsert.getFormu().getChamp("etat").setVisible(false);
        pageInsert.getFormu().getChamp("dispomale").setVisible(false);
        pageInsert.getFormu().getChamp("dispofemelle").setVisible(false);

        Liste batimentDestination = new Liste("idbatimentDestination", new Batiment(), "nomBatiment", "id");
        Liste parquetDestination = new Liste("idparquetDestination", new ParquetBatiment(), "val", "id");
        batimentDestination.setDeroulanteDependante(parquetDestination, "idbatiment", "onchange");
        TypeObjet sexe = new TypeObjet();
        sexe.setNomTable("SEXE");
        TypeObjet sante = new TypeObjet();
        sante.setNomTable("V_ETAT_SANTE_POUSSIN");
        pageInsert.getFormufle().changerEnChamp(new Liste[]{
            new Liste("idsexe", sexe, "val", "id"),
            new Liste("sante", sante, "val", "id"),
            batimentDestination,
            parquetDestination
        });

        Champ.setVisible(pageInsert.getFormufle().getChampFille("id"), false);
        Champ.setVisible(pageInsert.getFormufle().getChampFille("idmere"), false);
        Champ.setVisible(pageInsert.getFormufle().getChampFille("idbatiment"), false);
        Champ.setVisible(pageInsert.getFormufle().getChampFille("idparquet"), false);
        Champ.setVisible(pageInsert.getFormufle().getChampFille("idqualite"), false);
        pageInsert.getFormufle().getChamp("idsexe_0").setLibelle("Sexe");
        pageInsert.getFormufle().getChamp("sante_0").setLibelle("&Eacute;tat sant&eacute; (1-10)");
        pageInsert.getFormufle().getChamp("qte_0").setLibelle("Quantit&eacute;");
        pageInsert.getFormufle().getChamp("idbatimentDestination_0").setLibelle("B&acirc;timent destination");
        pageInsert.getFormufle().getChamp("idparquetDestination_0").setLibelle("Parquet destination");
        pageInsert.getFormufle().setColOrdre(new String[]{
            "idsexe", "sante", "qte", "idbatimentDestination", "idparquetDestination"
        });

        pageInsert.preparerDataFormu();
        pageInsert.getFormu().makeHtmlInsertTabIndex();
        pageInsert.getFormufle().makeHtmlInsertTableauIndex();
%>
<div class="content-wrapper">
    <h1><%= pageInsert.getTitre() %></h1>
    <div class="alert alert-info">
        <strong>R&egrave;gle sant&eacute; :</strong> 1 &agrave; 5 = Malade ; 6 &agrave; 10 = Non malade.
    </div>
    <form action="<%= pageInsert.getLien() %>?but=apresMultiple.jsp" method="post">
        <%= pageInsert.getFormu().getHtmlInsert() %>
        <%= pageInsert.getFormufle().getHtmlTableauInsert() %>
        <input name="acte" type="hidden" value="insert">
        <input name="bute" type="hidden" value="ferme/triagebatiment/triagebatimentparquet-fiche.jsp">
        <input name="classe" type="hidden" value="ferme.triageBatiment.TriageBatimentParquet">
        <input name="classefille" type="hidden" value="ferme.triageBatiment.TriageBatimentParquetDetail">
        <input name="nombreLigne" type="hidden" value="<%= nombreLignes %>">
        <input name="colonneMere" type="hidden" value="idmere">
    </form>
</div>
<%
    } catch (Exception e) {
        e.printStackTrace();
%>
<script>
    alert('<%= e.getMessage() %>');
    history.back();
</script>
<%
    }
%>
