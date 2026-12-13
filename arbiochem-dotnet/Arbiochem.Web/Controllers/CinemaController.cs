using System.Globalization;
using System.Net;
using System.Security.Claims;
using Arbiochem.Cinema.Models;
using Arbiochem.Cinema.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Arbiochem.Web.Controllers;

[Authorize, Route("cinema")]
public sealed class CinemaController(CinemaService cinema, IConfiguration configuration,
    ILogger<CinemaController> logger) : Controller
{
    private bool Local => HttpContext.Connection.RemoteIpAddress is { } ip && IPAddress.IsLoopback(ip);
    private string Utilisateur => User.FindFirstValue(ClaimTypes.NameIdentifier)
        ?? throw new InvalidOperationException("Utilisateur ERP non identifié.");

    [HttpGet("")]
    public IActionResult Index(string? seance)
    {
        if (!Local) return Forbid();
        if (string.IsNullOrWhiteSpace(configuration["APJ_ORACLE_CONNECTION"]))
            return StatusCode(503, "Connexion Oracle non configurée.");
        try
        {
            var seances = cinema.ListerSeances();
            var choisie = seances.FirstOrDefault(x => x.Id == seance) ?? seances.FirstOrDefault();
            return View(new CinemaPage(seances, choisie,
                choisie is null ? [] : cinema.ChargerPlan(choisie.Id),
                choisie is null ? null : cinema.FilmDeSeance(choisie.Id),
                choisie is null ? [] : cinema.RemisesDeSeance(choisie.Id),
                cinema.ListerClients(), cinema.ListerCaisses(), cinema.ListerModesPaiement(),
                cinema.ListerReservations(), cinema.ListerAchats()));
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Erreur cinéma Oracle");
            return StatusCode(503, "Impossible de consulter Oracle. Consultez les journaux du serveur.");
        }
    }

    [HttpGet("admin")]
    public IActionResult Admin(string? film, string? salle, DateTime? dateEffet)
    {
        if (!Local) return Forbid();
        try
        {
            var films = cinema.ListerFilms(); var salles = cinema.ListerSalles();
            film ??= films.FirstOrDefault()?.Id; salle ??= salles.FirstOrDefault()?.Id;
            var date = dateEffet ?? DateTime.Today;
            return View(new CinemaAdminPage(films, salles, cinema.ListerSeances(),
                salle is null ? [] : cinema.ListerRangeesSalle(salle),
                film is null || salle is null ? new Dictionary<string, decimal>() : cinema.TarifsFilmSalle(film, salle, date),
                salle is null ? [] : cinema.ListerRemisesSalle(salle), film, salle, date));
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Administration cinéma Oracle");
            return StatusCode(503, "Administration cinéma indisponible. Consultez les journaux.");
        }
    }

    private IActionResult Operation(Func<string> travail, bool admin, string? seance = null)
    {
        if (!Local) return Forbid();
        try { TempData["CinemaMessage"] = travail(); }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Opération cinéma refusée");
            TempData["CinemaErreur"] = ex is Oracle.ManagedDataAccess.Client.OracleException
                ? "Opération Oracle refusée. Vérifiez les données et réessayez." : ex.Message;
        }
        return admin ? RedirectToAction(nameof(Admin)) : RedirectToAction(nameof(Index), new { seance });
    }

    [HttpPost("reserver"), ValidateAntiForgeryToken]
    public IActionResult Reserver([FromForm] string idSeance, [FromForm] string idClient,
        [FromForm] string[] places, [FromForm] string tokenOperation) =>
        Operation(() => "Réservation " + cinema.Reserver(idSeance, idClient, places,
            Utilisateur, tokenOperation) + " enregistrée.", false, idSeance);

    [HttpPost("acheter"), ValidateAntiForgeryToken]
    public IActionResult Acheter([FromForm] string idSeance, [FromForm] string idClient,
        [FromForm] string[] places, [FromForm] string idCaisse,
        [FromForm] string idModePaiement, [FromForm] string tokenOperation) =>
        Operation(() => MessageAchat(cinema.Acheter(idSeance, idClient, places,
            idCaisse, idModePaiement, Utilisateur, tokenOperation)), false, idSeance);

    [HttpPost("acheter-reservation"), ValidateAntiForgeryToken]
    public IActionResult AcheterReservation([FromForm] string idReservation, [FromForm] string idSeance,
        [FromForm] string idCaisse, [FromForm] string idModePaiement,
        [FromForm] string tokenOperation) =>
        Operation(() => MessageAchat(cinema.AcheterReservation(idReservation,
            idCaisse, idModePaiement, Utilisateur, tokenOperation)), false, idSeance);

    [HttpPost("annuler-reservation"), ValidateAntiForgeryToken]
    public IActionResult AnnulerReservation([FromForm] string idReservation, [FromForm] string idSeance) =>
        Operation(() => { cinema.AnnulerReservation(idReservation); return "Réservation annulée."; }, false, idSeance);

    private static string MessageAchat(CinemaService.AchatResultat r) =>
        $"Achat {r.IdAchat} confirmé : facture {r.IdVente}, {r.Montant:N0} Ar encaissés ({r.IdMvtCaisse}).";

    [HttpPost("admin/film"), ValidateAntiForgeryToken]
    public IActionResult CreerFilm([FromForm] string titre, [FromForm] int dureeMinutes,
        [FromForm] string? description, [FromForm] string? realisateur,
        [FromForm] string? genre, [FromForm] string? classification) =>
        Operation(() => "Film créé : " + cinema.CreerFilm(titre, dureeMinutes,
            description, realisateur, genre, classification), true);

    [HttpPost("admin/salle"), ValidateAntiForgeryToken]
    public IActionResult CreerSalle([FromForm] string nom, [FromForm] int nombreRangees,
        [FromForm] int placesParRangee) =>
        Operation(() => "Salle créée : " + cinema.CreerSalle(nom, nombreRangees, placesParRangee), true);

    [HttpPost("admin/seance"), ValidateAntiForgeryToken]
    public IActionResult CreerSeance([FromForm] string idFilm, [FromForm] string idSalle,
        [FromForm] DateTime debut) =>
        Operation(() => "Séance créée : " + cinema.CreerSeance(idFilm, idSalle, debut), true);

    [HttpPost("admin/tarifs"), ValidateAntiForgeryToken]
    public IActionResult Tarifs([FromForm] string idFilm, [FromForm] string idSalle,
        [FromForm] DateTime dateEffet) => Operation(() =>
    {
        var prix = new Dictionary<string, decimal>();
        foreach (var r in cinema.ListerRangeesSalle(idSalle))
        {
            if (!decimal.TryParse(Request.Form[$"prix_{r.Id}"], NumberStyles.Number,
                CultureInfo.InvariantCulture, out var montant))
                throw new ArgumentException($"Prix invalide pour la rangée {r.Code}.");
            prix.Add(r.Id, montant);
        }
        cinema.DefinirTarifsSalle(idFilm, idSalle, prix, dateEffet);
        return "Tarifs datés enregistrés pour toutes les rangées.";
    }, true);

    [HttpPost("admin/remises"), ValidateAntiForgeryToken]
    public IActionResult Remises([FromForm] string idSalle) => Operation(() =>
    {
        var regles = new List<RemiseCinema>();
        foreach (var r in cinema.ListerRangeesSalle(idSalle))
        {
            var cible = Request.Form[$"cible_{r.Id}"].ToString();
            if (string.IsNullOrWhiteSpace(cible)) continue;
            if (!int.TryParse(Request.Form[$"seuil_{r.Id}"], out var seuil)
                || !int.TryParse(Request.Form[$"nombre_{r.Id}"], out var nombre)
                || !decimal.TryParse(Request.Form[$"valeur_{r.Id}"], NumberStyles.Number,
                    CultureInfo.InvariantCulture, out var valeur))
                throw new ArgumentException($"Remise invalide pour la rangée {r.Code}.");
            regles.Add(new(idSalle, r.Id, seuil, cible, nombre, valeur));
        }
        cinema.DefinirRemisesSalle(idSalle, regles);
        return "Remises de la salle enregistrées.";
    }, true);

    [HttpPost("admin/annuler-seance"), ValidateAntiForgeryToken]
    public IActionResult AnnulerSeance([FromForm] string idSeance) =>
        Operation(() => { cinema.AnnulerSeance(idSeance); return "Séance annulée."; }, true);

    [HttpPost("admin/retirer-salle"), ValidateAntiForgeryToken]
    public IActionResult RetirerSalle([FromForm] string idSalle) =>
        Operation(() => { cinema.RetirerSalle(idSalle); return "Salle retirée."; }, true);

    [HttpPost("admin/reinitialiser"), ValidateAntiForgeryToken]
    public IActionResult Reinitialiser([FromForm] string confirmation) =>
        Operation(() => confirmation == "REINITIALISER CINEMA"
            ? cinema.ReinitialiserDonneesTestCinema()
            : throw new ArgumentException("Saisissez REINITIALISER CINEMA pour confirmer."), true);
}

public sealed record CinemaPage(
    IReadOnlyList<CinemaService.SeanceInfo> Seances,
    CinemaService.SeanceInfo? Seance,
    IReadOnlyList<CinemaService.PlaceInfo> Places,
    CinemaService.FilmInfo? Film,
    IReadOnlyList<RemiseCinema> Remises,
    IReadOnlyList<CinemaService.Choix> Clients,
    IReadOnlyList<CinemaService.Choix> Caisses,
    IReadOnlyList<CinemaService.Choix> ModesPaiement,
    IReadOnlyList<CinemaService.ReservationInfo> Reservations,
    IReadOnlyList<CinemaService.AchatInfo> Achats);

public sealed record CinemaAdminPage(
    IReadOnlyList<CinemaService.Choix> Films,
    IReadOnlyList<CinemaService.Choix> Salles,
    IReadOnlyList<CinemaService.SeanceInfo> Seances,
    IReadOnlyList<CinemaService.RangeeInfo> Rangees,
    IReadOnlyDictionary<string, decimal> Tarifs,
    IReadOnlyList<RemiseCinema> Remises,
    string? FilmChoisi, string? SalleChoisie, DateTime DateEffet);
