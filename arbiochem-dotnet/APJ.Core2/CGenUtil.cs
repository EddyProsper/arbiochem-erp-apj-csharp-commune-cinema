using APJ.Core.Mapping;
using Oracle.ManagedDataAccess.Client;

namespace APJ.Core2;

/// <summary>Sous-ensemble ciblé de CGenUtil : save/rechercher avec critères typés.</summary>
public static class CGenUtil
{
    public static Task<IReadOnlyList<T>> RechercherAsync<T>(OracleConnection connection,
        IReadOnlyDictionary<string, object?> criteria, CancellationToken cancellationToken = default)
        where T : ClassMAPTable, new() => ClassMAPTable.SearchAsync<T>(connection, criteria, cancellationToken);

    public static async Task SaveAsync(ClassMAPTable item, OracleConnection connection,
        OracleTransaction transaction, CancellationToken cancellationToken = default)
    {
        // Le véritable CGenUtil.save(ClassMAPTable, Connection) construit un INSERT,
        // même si l'objet porte déjà une clé primaire.
        var count = await item.InsertAsync(connection, transaction, cancellationToken);
        if (count != 1) throw new InvalidOperationException("Sauvegarde APJ : une seule ligne attendue.");
    }

    public static async Task UpdateAsync(ClassMAPTable item, OracleConnection connection,
        OracleTransaction transaction, CancellationToken cancellationToken = default)
    {
        if (await item.UpdateAsync(connection, transaction, cancellationToken) != 1)
            throw new InvalidOperationException("Mise à jour APJ : une seule ligne attendue.");
    }
}
