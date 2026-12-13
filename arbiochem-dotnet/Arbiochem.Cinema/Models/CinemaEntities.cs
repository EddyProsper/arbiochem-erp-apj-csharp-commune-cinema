using APJ.Core.Mapping;

namespace Arbiochem.Cinema.Models;

public abstract class CinemaObjet(string table) : ClassEtat(table)
{
    public string? Id { get; set; }
    public override string? GetTuppleID() => Id;
}

public sealed class FilmCinema() : CinemaObjet("CINEMA_FILM")
{
    public string? Titre { get; set; }
    [OracleColumn("DUREE_MINUTES")] public int DureeMinutes { get; set; }
    public string? Description { get; set; }
    public string? Realisateur { get; set; }
    public string? Genre { get; set; }
    public string? Classification { get; set; }
}

public sealed class SalleCinema() : CinemaObjet("CINEMA_SALLE")
{
    public string? Nom { get; set; }
}

public sealed class RangeeCinema() : CinemaObjet("CINEMA_RANGEE")
{
    [OracleColumn("IDSALLE")] public string? IdSalle { get; set; }
    public string? Code { get; set; }
    [OracleColumn("ORDRE_AFFICHAGE")] public int OrdreAffichage { get; set; }
}

public sealed class PlaceCinema() : CinemaObjet("CINEMA_PLACE")
{
    [OracleColumn("IDRANGEE")] public string? IdRangee { get; set; }
    public int Numero { get; set; }
    public string? Code { get; set; }
}

public sealed class SeanceCinema() : CinemaObjet("CINEMA_SEANCE")
{
    [OracleColumn("IDFILM")] public string? IdFilm { get; set; }
    [OracleColumn("IDSALLE")] public string? IdSalle { get; set; }
    [OracleColumn("DATE_DEBUT")] public DateTime DateDebut { get; set; }
    [OracleColumn("DATE_FIN")] public DateTime DateFin { get; set; }
    public string? Statut { get; set; }
}

[IgnoreMappedProperty("Etat")]
public sealed class ReservationCinema() : CinemaObjet("CINEMA_RESERVATION")
{
    [OracleColumn("IDSEANCE")] public string? IdSeance { get; set; }
    [OracleColumn("IDCLIENT")] public string? IdClient { get; set; }
    [OracleColumn("DATE_RESERVATION")] public DateTime DateReservation { get; set; }
    public string? Statut { get; set; }
    [OracleColumn("TOKEN_OPERATION")] public string? TokenOperation { get; set; }
    [OracleColumn("CREE_PAR")] public string? CreePar { get; set; }
}

[IgnoreMappedProperty("Etat")]
public sealed class BilletCinema() : CinemaObjet("CINEMA_BILLET")
{
    [OracleColumn("IDRESERVATION")] public string? IdReservation { get; set; }
    [OracleColumn("IDACHAT")] public string? IdAchat { get; set; }
    [OracleColumn("IDSEANCE")] public string? IdSeance { get; set; }
    [OracleColumn("IDPLACE")] public string? IdPlace { get; set; }
    [OracleColumn("PRIX_APPLIQUE")] public decimal PrixApplique { get; set; }
    public string? Statut { get; set; }
    [OracleColumn("IDVENTEDETAIL")] public string? IdVenteDetail { get; set; }
    [OracleColumn("DATE_CREATION")] public DateTime DateCreation { get; set; }
}

public sealed record TariffVersion(string IdFilm, string IdRangee, DateTime DateEffet, decimal Prix);
public sealed record RemiseCinema(string IdSalle, string CategorieReservee, int NombrePlace,
    string CategorieRemise, int NombrePlaceRemise, decimal Valeur, string Id = "");
public sealed record PlaceTarifee(string Id, string IdRangee, int Numero, decimal PrixActuel)
{
    public decimal PrixApplique { get; set; } = PrixActuel;
}
