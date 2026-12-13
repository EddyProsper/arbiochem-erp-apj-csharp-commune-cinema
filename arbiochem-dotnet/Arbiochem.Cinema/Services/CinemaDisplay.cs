using Arbiochem.Cinema.Models;

namespace Arbiochem.Cinema.Services;

public sealed partial class CinemaService
{
    public sealed record FilmInfo(string Id, string Titre, string? Realisateur,
        string? Genre, string? Classification, int DureeMinutes, string? Description);

    public FilmInfo? FilmDeSeance(string idSeance)
    {
        using var c = Ouvrir();
        using var cmd = Command(c, null,
            "select f.id,f.titre,f.realisateur,f.genre,f.classification,f.duree_minutes,f.description " +
            "from cinema_seance s join cinema_film f on f.id=s.idfilm where s.id=:id", ("id", idSeance));
        using var r = cmd.ExecuteReader();
        if (!r.Read()) return null;
        return new(r.GetString(0), r.GetString(1), r.IsDBNull(2) ? null : r.GetString(2),
            r.IsDBNull(3) ? null : r.GetString(3), r.IsDBNull(4) ? null : r.GetString(4),
            r.GetInt32(5), r.IsDBNull(6) ? null : r.GetString(6));
    }

    public IReadOnlyList<RemiseCinema> RemisesDeSeance(string idSeance)
    {
        using var c = Ouvrir();
        using var cmd = Command(c, null,
            "select idsalle from cinema_seance where id=:id", ("id", idSeance));
        var salle = cmd.ExecuteScalar() as string;
        return salle is null ? [] : ListerRemisesSalle(salle);
    }

    public void SupprimerRemisesSalle(string idSalle) => DefinirRemisesSalle(idSalle, []);
}
