using System.Reflection;
using APJ.Core.Mapping;

namespace APJ.Core2.Affichage;

/// <summary>
/// Équivalent Razor ciblé de PageInsert/getFormu/getChamp : les champs sont déduits
/// des propriétés APJ mappées, puis leurs libellés sont configurés par la page.
/// </summary>
public sealed class PageInsert<T> where T : ClassMAPTable, new()
{
    private readonly FormulaireApj _formu = new(typeof(T));
    public FormulaireApj GetFormu() => _formu;
}

public sealed class FormulaireApj
{
    private readonly Dictionary<string, ChampApj> _champs;

    internal FormulaireApj(Type type)
    {
        _champs = type.GetProperties(BindingFlags.Public | BindingFlags.Instance)
            .Where(p => p.CanRead && p.CanWrite && p.GetCustomAttribute<NotMappedAttribute>() is null)
            .Select(p => new ChampApj(p.Name,
                p.GetCustomAttribute<OracleColumnAttribute>()?.Name ?? p.Name,
                p.PropertyType))
            .ToDictionary(c => c.Nom, StringComparer.OrdinalIgnoreCase);
    }

    public ChampApj GetChamp(string nom) => _champs.TryGetValue(nom, out var champ)
        ? champ : throw new ArgumentException($"Champ APJ introuvable : {nom}", nameof(nom));
}

public sealed class ChampApj(string nom, string colonne, Type type)
{
    public string Nom { get; } = nom;
    public string ColonneOracle { get; } = colonne;
    public Type Type { get; } = type;
    public string Libelle { get; private set; } = nom;
    public string? Defaut { get; private set; }
    public ChampApj SetLibelle(string libelle)
    {
        Libelle = string.IsNullOrWhiteSpace(libelle)
            ? throw new ArgumentException("Libellé vide.", nameof(libelle)) : libelle;
        return this;
    }
    public ChampApj SetDefaut(string? valeur) { Defaut = valeur; return this; }
}
