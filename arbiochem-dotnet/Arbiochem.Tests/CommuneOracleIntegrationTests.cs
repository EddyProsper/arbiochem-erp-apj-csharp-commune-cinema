using Arbiochem.Commune.Services;
using Oracle.ManagedDataAccess.Client;

namespace Arbiochem.Tests;

public sealed class CommuneOracleIntegrationTests
{
    [Fact]
    [Trait("Category", "OracleCommuneOptIn")]
    public void PopulationInitialeEtCarteDemo()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("COMMUNE_ORACLE_INTEGRATION") != "1") return;
        var service = new CommuneService(chaine);
        var tableau = service.Tableau("DEMO_COM_A", new DateTime(2026, 11, 15),
            new DateTime(2026, 1, 1), new DateTime(2026, 11, 15));
        Assert.Equal(10, tableau.Population);
        Assert.Equal(6, tableau.ParFokontany.Single(x => x.IdFokontany == "DEMO_F1").Population);
        Assert.Equal(4, tableau.ParFokontany.Single(x => x.IdFokontany == "DEMO_F2").Population);
        Assert.Equal(4, service.Carte("DEMO_COM_A", null, new DateTime(2026, 11, 15)).Count);
    }

    [Fact]
    [Trait("Category", "OracleCommuneOptIn")]
    public async Task DemandeFacturePaiementPartielDocumentEtAntiDoublon()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("COMMUNE_ORACLE_INTEGRATION") != "1") return;
        var service = new CommuneService(chaine);
        const string type = "DEMO_CERT_RES";
        var caisse = service.Caisses().First().Id;
        var mode = service.ModesPaiement().First().Id;
        string? demande = null;
        try
        {
            demande = await service.DemanderActe("DEMO_COM_A", type, "DEMO_P12",
                "DEMO_P01", 1, null, "Autorisation test", null, null);
            var facture = await service.ValiderDemande(demande, "test-commune");
            Assert.Equal(3_000m, facture.Montant);
            Assert.Equal(3_000m, facture.Reste);
            await Assert.ThrowsAsync<InvalidOperationException>(() =>
                service.ValiderDemande(demande, "test-commune"));
            var token1 = Guid.NewGuid().ToString("N");
            var p1 = await service.EncaisserDemande(demande, 1_000m, caisse, mode,
                "test-commune", token1);
            Assert.Equal(2_000m, p1.Reste);
            var identique = await service.EncaisserDemande(demande, 1_000m, caisse, mode,
                "test-commune", token1);
            Assert.Equal(p1.IdMouvement, identique.IdMouvement);
            var p2 = await service.EncaisserDemande(demande, 2_000m, caisse, mode,
                "test-commune", Guid.NewGuid().ToString("N"));
            Assert.Equal(0m, p2.Reste);
            await service.Delivrer(demande);
            var document = service.Document(demande);
            Assert.Equal(demande, document.Reference);
            Assert.Equal(3_000m, document.Paye);
        }
        finally
        {
            if (demande is not null) NettoyerDemande(chaine, demande);
        }
    }

    [Fact]
    [Trait("Category", "OracleCommuneOptIn")]
    public async Task ImpotAnnuelDeuxPaiementsEtReste()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("COMMUNE_ORACLE_INTEGRATION") != "1") return;
        var service = new CommuneService(chaine);
        string? imposition = null;
        try
        {
            imposition = await service.CreerImposition("DEMO_L1", "DEMO_P03", 2049, 120_000m);
            await Assert.ThrowsAsync<OracleException>(() =>
                service.CreerImposition("DEMO_L1", "DEMO_P03", 2049, 120_000m));
            var facture = await service.FacturerImposition(imposition, "test-commune");
            Assert.Equal(120_000m, facture.Reste);
            await Assert.ThrowsAsync<InvalidOperationException>(() =>
                service.FacturerImposition(imposition, "test-commune"));
            var caisse = service.Caisses().First().Id;
            var mode = service.ModesPaiement().First().Id;
            var p1 = await service.EncaisserImposition(imposition, 30_000m, caisse, mode,
                "test-commune", Guid.NewGuid().ToString("N"));
            Assert.Equal(90_000m, p1.Reste);
            var p2 = await service.EncaisserImposition(imposition, 50_000m, caisse, mode,
                "test-commune", Guid.NewGuid().ToString("N"));
            Assert.Equal(80_000m, p2.Paye);
            Assert.Equal(40_000m, p2.Reste);
        }
        finally
        {
            if (imposition is not null) NettoyerFacture(chaine, imposition, false);
        }
    }

    [Fact]
    [Trait("Category", "OracleCommuneOptIn")]
    public async Task NaissanceMariageDeplacementDecesEtHistorique()
    {
        var chaine = Environment.GetEnvironmentVariable("APJ_ORACLE_CONNECTION");
        if (string.IsNullOrWhiteSpace(chaine) ||
            Environment.GetEnvironmentVariable("COMMUNE_ORACLE_INTEGRATION") != "1") return;
        var s = new CommuneService(chaine);
        var ids = new Dictionary<string, string>();
        DateTime d(int jour) => new(2026, 12, jour);
        int Population(int jour) => s.Tableau(ids["commune"], d(jour), d(1), d(jour)).Population;
        try
        {
            var suffixe = Guid.NewGuid().ToString("N")[..10];
            ids["commune"] = await s.CreerCommune("Test Commune " + suffixe, null, null);
            ids["f1"] = await s.CreerFokontany(ids["commune"], "F1");
            ids["f2"] = await s.CreerFokontany(ids["commune"], "F2");
            ids["l1"] = await s.CreerLogement("L1 " + suffixe, ids["f1"], null,
                null, -18.9m, 47.5m, null);
            ids["l2"] = await s.CreerLogement("L2 " + suffixe, ids["f2"], null,
                null, null, null, null);
            ids["p1"] = await s.CreerPersonne("TestPere " + suffixe, null, "M",
                d(1).AddYears(-30), null, null, null);
            ids["p2"] = await s.CreerPersonne("TestMere " + suffixe, null, "F",
                d(1).AddYears(-28), null, null, null);
            await s.Deplacer(ids["p1"], ids["l1"], d(1), "Extérieur", null, null);
            Assert.Equal(1, Population(1));
            ids["declaration"] = await s.PreparerNaissance("TestEnfant " + suffixe,
                null, "F", d(2), ids["p1"], ids["p2"], ids["l1"]);
            Assert.Equal(1, Population(2));
            ids["enfant"] = await s.ConfirmerNaissance(ids["declaration"], d(2),
                "Test", "TEST-NAI-" + suffixe);
            await Assert.ThrowsAsync<InvalidOperationException>(() =>
                s.ConfirmerNaissance(ids["declaration"], d(2), "Test", "bis"));
            Assert.Equal(2, Population(2));
            ids["mariage"] = await s.Marier(ids["p1"], ids["p2"], d(3), "Mairie",
                ids["commune"], true, null, null, true, ids["l1"]);
            Assert.Equal(3, Population(3));
            await s.Deplacer(ids["enfant"], ids["l2"], d(4), null, null, null);
            Assert.Equal(3, Population(4));
            Assert.Equal(2, s.Tableau(ids["commune"], d(4), d(1), d(4))
                .ParFokontany.Single(x => x.IdFokontany == ids["f1"]).Population);
            await s.Deceder(ids["p1"], d(5), "Test", "TEST-DEC-" + suffixe);
            await Assert.ThrowsAsync<InvalidOperationException>(() =>
                s.Deceder(ids["p1"], d(6), "Test", "bis"));
            Assert.Equal(2, Population(5));
            Assert.Equal(1, Population(1));
        }
        finally
        {
            if (ids.ContainsKey("commune")) NettoyerEtatCivil(chaine, ids);
        }
    }

    private static void NettoyerEtatCivil(string chaine, Dictionary<string, string> ids)
    {
        using var c = new OracleConnection(chaine); c.Open();
        using var t = c.BeginTransaction();
        void Delete(string sql, string key)
        {
            if (!ids.TryGetValue(key, out var id)) return;
            using var cmd = new OracleCommand(sql, c) { Transaction = t };
            cmd.Parameters.Add(new OracleParameter("id", id));
            cmd.ExecuteNonQuery();
        }
        foreach (var key in new[] { "p1", "p2", "enfant" })
        {
            Delete("delete from com_deces where idpersonne=:id", key);
            Delete("delete from com_deplacement where idpersonne=:id", key);
            Delete("delete from com_residence where idpersonne=:id", key);
        }
        Delete("delete from com_mariage where id=:id", "mariage");
        Delete("delete from com_naissance where iddeclaration=:id", "declaration");
        Delete("delete from com_filiation where idenfant=:id", "enfant");
        Delete("delete from com_decl_naissance where id=:id", "declaration");
        foreach (var key in new[] { "enfant", "p1", "p2" })
            Delete("delete from com_personne where id=:id", key);
        foreach (var key in new[] { "l1", "l2" })
            Delete("delete from com_logement where id=:id", key);
        foreach (var key in new[] { "f1", "f2" })
            Delete("delete from com_fokontany where id=:id", key);
        Delete("delete from com_commune where id=:id", "commune");
        t.Commit();
    }

    private static void NettoyerDemande(string chaine, string demande)
        => NettoyerFacture(chaine, demande, true);

    private static void NettoyerFacture(string chaine, string source, bool demande)
    {
        using var c = new OracleConnection(chaine); c.Open();
        using var t = c.BeginTransaction();
        void Exec(string sql)
        {
            using var cmd = new OracleCommand(sql, c) { Transaction = t };
            cmd.Parameters.Add(new OracleParameter("source", source));
            cmd.ExecuteNonQuery();
        }
        var table = demande ? "com_demande_acte" : "com_imposition";
        var paiement = demande ? "iddemande" : "idimposition";
        Exec("delete from compta_lettrage where id in " +
            "(select distinct lettrage from compta_sous_ecriture where idmere in " +
            "(select id from compta_ecriture where idobjet in " +
            $"(select idvente from {table} where id=:source) or idobjet in " +
            $"(select idmvtcaisse from com_paiement where {paiement}=:source)))");
        Exec("delete from compta_sous_ecriture where idmere in (select id from compta_ecriture " +
            $"where idobjet in (select idvente from {table} where id=:source) " +
            $"or idobjet in (select idmvtcaisse from com_paiement where {paiement}=:source))");
        Exec("delete from compta_ecriture where idobjet in " +
            $"(select idvente from {table} where id=:source) or idobjet in " +
            $"(select idmvtcaisse from com_paiement where {paiement}=:source)");
        Exec("delete from liaisonpaiement where id1 in " +
            $"(select idmvtcaisse from com_paiement where {paiement}=:source)");
        Exec($"delete from com_paiement where {paiement}=:source");
        Exec("delete from mouvementcaisse where idorigine in " +
            $"(select idvente from {table} where id=:source)");
        Exec($"update {table} set idvente=null where id=:source");
        Exec("delete from vente_details where idorigine=:source");
        Exec("delete from vente where idorigine=:source and numerofacture='COM-'||:source");
        Exec($"delete from {table} where id=:source");
        t.Commit();
    }
}
