using APJ.Core.Mapping;

namespace Arbiochem.Commune.Models;

public abstract class ObjetCommune(string table) : ClassMAPTable(table)
{
    public string? Id { get; set; }
    public override string? GetTuppleID() => Id;
}

public abstract class ObjetCommuneEtat(string table) : ClassEtat(table)
{
    public string? Id { get; set; }
    public override string? GetTuppleID() => Id;
}

public sealed class Commune : ObjetCommuneEtat
{
    public Commune() : base("COM_COMMUNE") { }
    public string? Nom { get; set; }
    public string? Description { get; set; }
    public string? Informations { get; set; }
}

public sealed class Fokontany : ObjetCommuneEtat
{
    public Fokontany() : base("COM_FOKONTANY") { }
    [OracleColumn("IDCOMMUNE")] public string? IdCommune { get; set; }
    public string? Nom { get; set; }
}

public sealed class Personne : ObjetCommuneEtat
{
    public Personne() : base("COM_PERSONNE") { }
    public string? Nom { get; set; }
    public string? Prenom { get; set; }
    public string? Sexe { get; set; }
    [OracleColumn("DATE_NAISSANCE")] public DateTime? DateNaissance { get; set; }
    [OracleColumn("LIEU_NAISSANCE")] public string? LieuNaissance { get; set; }
    public string? Cin { get; set; }
    public string? Situation { get; set; }
    [OracleColumn("DATE_DECES")] public DateTime? DateDeces { get; set; }
    public string? Contact { get; set; }
    [OracleColumn("IDCLIENT")] public string? IdClient { get; set; }
}

public sealed class Logement : ObjetCommuneEtat
{
    public Logement() : base("COM_LOGEMENT") { }
    public string? Reference { get; set; }
    [OracleColumn("IDFOKONTANY")] public string? IdFokontany { get; set; }
    public string? Adresse { get; set; }
    [OracleColumn("IDPROPRIETAIRE")] public string? IdProprietaire { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public string? Description { get; set; }
}

public sealed class Residence : ObjetCommune
{
    public Residence() : base("COM_RESIDENCE") { }
    [OracleColumn("IDPERSONNE")] public string? IdPersonne { get; set; }
    [OracleColumn("IDLOGEMENT")] public string? IdLogement { get; set; }
    [OracleColumn("DATE_ENTREE")] public DateTime DateEntree { get; set; }
    [OracleColumn("DATE_SORTIE")] public DateTime? DateSortie { get; set; }
    public string? Motif { get; set; }
    public int Principale { get; set; } = 1;
}

public sealed class Filiation : ObjetCommune
{
    public Filiation() : base("COM_FILIATION") { }
    [OracleColumn("IDENFANT")] public string? IdEnfant { get; set; }
    [OracleColumn("IDPARENT")] public string? IdParent { get; set; }
    [OracleColumn("TYPE_PARENT")] public string? TypeParent { get; set; }
}

public sealed record Choix(string Id, string Libelle);
public sealed record PopulationLigne(string IdFokontany, string Fokontany, int Population, int Hommes, int Femmes);
public sealed record TableauBord(string Commune, DateTime DateReference, int Population,
    int Hommes, int Femmes, int Fokontany, int Logements, int Naissances, int Deces,
    int Mariages, int Divorces, int Arrivees, int Departs, decimal RecettesActes,
    decimal RecettesImpot, IReadOnlyList<PopulationLigne> ParFokontany);
public sealed record ResidenceLigne(string Logement, string Fokontany, string Commune,
    DateTime Entree, DateTime? Sortie, string? Motif);
public sealed record PersonneFiche(string Id, string Nom, string? Prenom, string Sexe,
    DateTime? Naissance, DateTime? Deces, string Situation, string? Cin,
    IReadOnlyList<ResidenceLigne> Residences, IReadOnlyList<Choix> Parents,
    IReadOnlyList<Choix> Enfants, IReadOnlyList<Choix> Conjoints,
    IReadOnlyList<string> Deplacements, IReadOnlyList<string> Actes);
