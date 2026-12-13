using System.Net;
using System.Security.Claims;
using Arbiochem.Commune.Models;
using Arbiochem.Commune.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Arbiochem.Web.Controllers;

[Authorize(AuthenticationSchemes = "CommuneCookie", Roles = "CommuneAdmin")]
[Route("commune")]
public sealed class CommuneController(CommuneService service,
    ILogger<CommuneController> logger) : Controller
{
    private bool Local => HttpContext.Connection.RemoteIpAddress is { } ip && IPAddress.IsLoopback(ip);
    private string Utilisateur => User.FindFirstValue(ClaimTypes.NameIdentifier) ?? "commune";

    [HttpGet("")]
    public IActionResult Index(string? commune, DateTime? date, DateTime? debut, DateTime? fin)
    {
        if (!Local) return Forbid();
        try
        {
            var communes = service.Communes(); commune ??= communes.FirstOrDefault()?.Id;
            var jour = date?.Date ?? DateTime.Today;
            var periodeDebut = debut?.Date ?? new DateTime(jour.Year, 1, 1);
            var periodeFin = fin?.Date ?? jour;
            return View(new CommunePage(communes, service.Fokontany(), service.Logements(),
                service.Personnes(), service.TypesActes(), service.Declarations(),
                service.Mariages(), service.Caisses(), service.ModesPaiement(),
                commune is null ? null : service.Tableau(commune, jour, periodeDebut, periodeFin),
                service.Demandes(commune), service.Impositions(commune), commune, jour,
                periodeDebut, periodeFin));
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Lecture du module communal");
            return StatusCode(503, "Module communal indisponible. Vérifiez Oracle et les journaux.");
        }
    }

    private async Task<IActionResult> Operation(Func<Task<string>> action, string? cible = null)
    {
        if (!Local) return Forbid();
        try { TempData["CommuneMessage"] = await action(); }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Opération communale refusée");
            TempData["CommuneErreur"] = ex is Oracle.ManagedDataAccess.Client.OracleException
                ? "Opération refusée par Oracle ; consultez les journaux du serveur." : ex.Message;
        }
        return LocalRedirect(cible is null ? "/commune" : "/commune#" + cible);
    }

    [HttpPost("communes"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerCommune(string nom, string? description, string? informations) =>
        Operation(async () => "Commune créée : " + await service.CreerCommune(nom, description, informations), "territoire");

    [HttpPost("fokontany"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerFokontany(string idCommune, string nom) =>
        Operation(async () => "Fokontany créé : " + await service.CreerFokontany(idCommune, nom), "territoire");

    [HttpPost("personnes"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerPersonne(string nom, string? prenom, string sexe,
        DateTime? dateNaissance, string? lieuNaissance, string? cin, string? contact) =>
        Operation(async () => "Personne créée : " + await service.CreerPersonne(nom, prenom, sexe,
            dateNaissance, lieuNaissance, cin, contact), "population");

    [HttpPost("logements"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerLogement(string reference, string idFokontany,
        string? adresse, string? idProprietaire, decimal? latitude, decimal? longitude,
        string? description) => Operation(async () =>
            "Logement créé : " + await service.CreerLogement(reference, idFokontany,
                adresse, idProprietaire, latitude, longitude, description), "logements");

    [HttpPost("logements/modifier"), ValidateAntiForgeryToken]
    public Task<IActionResult> ModifierLogement(string idLogement, string? adresse,
        string? idProprietaire, decimal? latitude, decimal? longitude,
        string? description) => Operation(async () =>
        {
            await service.ModifierLogement(idLogement, adresse, idProprietaire,
                latitude, longitude, description);
            return "Logement mis à jour.";
        }, "logements");

    [HttpPost("deplacements"), ValidateAntiForgeryToken]
    public Task<IActionResult> Deplacer(string idPersonne, string? nouveauLogement,
        DateTime dateEffective, string? communeOrigine, string? communeDestination,
        string? motif) => Operation(async () =>
        {
            await service.Deplacer(idPersonne, nouveauLogement, dateEffective,
                communeOrigine, communeDestination, motif);
            return "Déplacement et historique de résidence enregistrés.";
        }, "deplacements");

    [HttpPost("naissances/preparer"), ValidateAntiForgeryToken]
    public Task<IActionResult> PreparerNaissance(string nom, string? prenom, string sexe,
        DateTime? datePrevue, string? idPere, string? idMere, string? idLogement) =>
        Operation(async () => "Déclaration préparée : " + await service.PreparerNaissance(
            nom, prenom, sexe, datePrevue, idPere, idMere, idLogement), "naissances");

    [HttpPost("naissances/confirmer"), ValidateAntiForgeryToken]
    public Task<IActionResult> ConfirmerNaissance(string idDeclaration, DateTime dateNaissance,
        string lieu, string referenceActe, string? idLogement) =>
        Operation(async () => "Naissance confirmée, enfant : " + await service.ConfirmerNaissance(
            idDeclaration, dateNaissance, lieu, referenceActe, idLogement), "naissances");

    [HttpPost("mariages"), ValidateAntiForgeryToken]
    public Task<IActionResult> Marier(string idPersonne1, string idPersonne2, DateTime dateMariage,
        string lieu, string idCommune, bool mariageLocal, string? communeExterieure,
        string? referenceExterieure,
        bool habiterEnsemble, string? logementCommun) =>
        Operation(async () => "Mariage enregistré : " + await service.Marier(idPersonne1,
            idPersonne2, dateMariage, lieu, idCommune, mariageLocal, communeExterieure,
            referenceExterieure, habiterEnsemble, logementCommun), "mariages");

    [HttpPost("divorces"), ValidateAntiForgeryToken]
    public Task<IActionResult> Divorcer(string idMariage, DateTime dateDivorce, string? referenceActe) =>
        Operation(async () => { await service.Divorcer(idMariage, dateDivorce, referenceActe);
            return "Divorce enregistré ; liens parent-enfant conservés."; }, "mariages");

    [HttpPost("deces"), ValidateAntiForgeryToken]
    public Task<IActionResult> Deceder(string idPersonne, DateTime dateDeces, string lieu,
        string referenceActe) => Operation(async () =>
            "Décès enregistré : " + await service.Deceder(idPersonne, dateDeces,
                lieu, referenceActe), "etat-civil");

    [HttpPost("types-actes"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerTypeActe(string designation, string? description, decimal tarif) =>
        Operation(async () => "Type d'acte créé : " + await service.CreerTypeActe(
            designation, description, tarif), "actes");

    [HttpPost("types-actes/tarif"), ValidateAntiForgeryToken]
    public Task<IActionResult> ModifierTarifActe(string idType, decimal tarif) =>
        Operation(async () =>
        {
            await service.ModifierTarifActe(idType, tarif);
            return "Nouveau tarif enregistré. Les demandes et factures antérieures gardent leur prix.";
        }, "actes");

    [HttpPost("demandes"), ValidateAntiForgeryToken]
    public Task<IActionResult> DemanderActe(string idCommune, string idType,
        string idDemandeur, string idConcerne, int exemplaires,
        string? referenceEvenement, string? justificatif, string? typeCin, string? remarque) =>
        Operation(async () => "Demande enregistrée : " + await service.DemanderActe(
            idCommune, idType, idDemandeur, idConcerne, exemplaires,
            referenceEvenement, justificatif, typeCin, remarque), "actes");

    [HttpPost("demandes/valider"), ValidateAntiForgeryToken]
    public Task<IActionResult> ValiderDemande(string idDemande) => Operation(async () =>
    {
        var f = await service.ValiderDemande(idDemande, Utilisateur);
        return f.IdVente == "" ? "Demande gratuite validée." :
            $"Facture ERP {f.IdVente} créée : {f.Montant:N0} Ar, payé 0 Ar.";
    }, "actes");

    [HttpPost("demandes/encaisser"), ValidateAntiForgeryToken]
    public Task<IActionResult> EncaisserDemande(string idDemande, decimal montant,
        string idCaisse, string idModePaiement, string tokenOperation) => Operation(async () =>
    {
        var p = await service.EncaisserDemande(idDemande, montant, idCaisse,
            idModePaiement, Utilisateur, tokenOperation);
        return $"Encaissement {p.IdMouvement} : {p.Montant:N0} Ar ; reste {p.Reste:N0} Ar.";
    }, "actes");

    [HttpPost("demandes/delivrer"), ValidateAntiForgeryToken]
    public Task<IActionResult> Delivrer(string idDemande) => Operation(async () =>
    { await service.Delivrer(idDemande); return "Document délivré et prêt à imprimer."; }, "actes");

    [HttpPost("impositions"), ValidateAntiForgeryToken]
    public Task<IActionResult> CreerImposition(string idLogement, string idRedevable,
        int annee, decimal montant) => Operation(async () =>
            "Imposition annuelle créée : " + await service.CreerImposition(
                idLogement, idRedevable, annee, montant), "impots");

    [HttpPost("impositions/facturer"), ValidateAntiForgeryToken]
    public Task<IActionResult> FacturerImposition(string idImposition) => Operation(async () =>
    {
        var f = await service.FacturerImposition(idImposition, Utilisateur);
        return f.IdVente == "" ? "Imposition nulle soldée." :
            $"Facture ERP {f.IdVente} créée : {f.Montant:N0} Ar.";
    }, "impots");

    [HttpPost("impositions/encaisser"), ValidateAntiForgeryToken]
    public Task<IActionResult> EncaisserImposition(string idImposition, decimal montant,
        string idCaisse, string idModePaiement, string tokenOperation) => Operation(async () =>
    {
        var p = await service.EncaisserImposition(idImposition, montant, idCaisse,
            idModePaiement, Utilisateur, tokenOperation);
        return $"Encaissement fiscal {p.IdMouvement} : {p.Montant:N0} Ar ; reste {p.Reste:N0} Ar.";
    }, "impots");

    [HttpGet("personnes/{id}")]
    public IActionResult Personne(string id)
    {
        if (!Local) return Forbid();
        try { return View(service.FichePersonne(id)); }
        catch (Exception ex) { logger.LogWarning(ex, "Fiche personne refusée"); return NotFound(); }
    }

    [HttpGet("logements/{id}")]
    public IActionResult Logement(string id, DateTime? date)
    {
        if (!Local) return Forbid();
        try { ViewBag.DateReference = date?.Date ?? DateTime.Today; return View(service.FicheLogement(id)); }
        catch (Exception ex) { logger.LogWarning(ex, "Fiche logement refusée"); return NotFound(); }
    }

    [HttpGet("carte")]
    public IActionResult Carte(string? commune, string? fokontany, DateTime? date)
    {
        if (!Local) return Forbid();
        return View(service.Carte(commune, fokontany, date ?? DateTime.Today));
    }

    [HttpGet("documents/{id}")]
    public IActionResult Document(string id)
    {
        if (!Local) return Forbid();
        try { return View(service.Document(id)); }
        catch (Exception ex) { logger.LogWarning(ex, "Document refusé"); return NotFound(); }
    }
}

public sealed record CommunePage(
    IReadOnlyList<Choix> Communes, IReadOnlyList<Choix> Fokontany,
    IReadOnlyList<Choix> Logements, IReadOnlyList<Choix> Personnes,
    IReadOnlyList<Choix> TypesActes, IReadOnlyList<Choix> Declarations,
    IReadOnlyList<Choix> Mariages, IReadOnlyList<Choix> Caisses,
    IReadOnlyList<Choix> ModesPaiement, TableauBord? Tableau,
    IReadOnlyList<CommuneService.DemandeInfo> Demandes,
    IReadOnlyList<CommuneService.ImpotInfo> Impositions,
    string? CommuneChoisie, DateTime Date, DateTime Debut, DateTime Fin);
