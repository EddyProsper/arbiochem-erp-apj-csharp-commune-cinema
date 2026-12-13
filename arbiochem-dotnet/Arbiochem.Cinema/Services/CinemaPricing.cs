using Arbiochem.Cinema.Models;

namespace Arbiochem.Cinema.Services;

/// <summary>Équivalent des règles de tarifsFilmSalle et appliquerRemises du CinemaService Java.</summary>
public static class CinemaPricing
{
    public static decimal PrixAlaDate(IEnumerable<TariffVersion> versions, string idFilm,
        string idRangee, DateTime dateSeance)
    {
        var version = versions.Where(x => x.IdFilm == idFilm && x.IdRangee == idRangee
                && x.DateEffet <= dateSeance)
            .OrderByDescending(x => x.DateEffet).FirstOrDefault();
        return version?.Prix ?? throw new InvalidOperationException("Tarif film + rangée manquant à la date de séance.");
    }

    public static void AppliquerRemises(IList<PlaceTarifee> places, IEnumerable<RemiseCinema> regles)
    {
        var dejaRemises = new HashSet<string>(StringComparer.Ordinal);
        foreach (var regle in regles.OrderByDescending(x => x.Valeur).ThenBy(x => x.Id, StringComparer.Ordinal))
        {
            if (regle.NombrePlace < 1 || regle.NombrePlaceRemise < 1 || regle.Valeur <= 0
                    || regle.Valeur > 100 || regle.CategorieReservee == regle.CategorieRemise)
                throw new ArgumentException("Règle de remise invalide.");
            int sources = places.Count(p => p.IdRangee == regle.CategorieReservee);
            int autorise = sources / regle.NombrePlace * regle.NombrePlaceRemise;
            foreach (var cible in places.Where(p => p.IdRangee == regle.CategorieRemise
                    && !dejaRemises.Contains(p.Id)).OrderBy(p => p.Numero).ThenBy(p => p.Id)
                    .Take(autorise))
            {
                cible.PrixApplique = Math.Round(cible.PrixActuel * (100 - regle.Valeur) / 100,
                    2, MidpointRounding.AwayFromZero);
                dejaRemises.Add(cible.Id);
            }
        }
    }
}
