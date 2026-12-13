using Oracle.ManagedDataAccess.Client;

namespace APJ.Core.Mapping;

public abstract class ClassFille(string nomTable) : ClassEtat(nomTable)
{
    public abstract string LiaisonMere { get; set; }
}

public abstract class ClassMere<TFille>(string nomTable) : ClassEtat(nomTable)
    where TFille : ClassFille
{
    public List<TFille> Filles { get; } = [];

    public async Task CreateWithChildrenAsync(OracleConnection connection, OracleTransaction transaction,
        CancellationToken cancellationToken = default)
    {
        if (await InsertAsync(connection, transaction, cancellationToken) != 1)
            throw new InvalidOperationException("Insertion mère échouée.");
        foreach (var fille in Filles)
        {
            fille.LiaisonMere = GetTuppleID() ?? throw new InvalidOperationException("Identifiant mère absent.");
            if (await fille.InsertAsync(connection, transaction, cancellationToken) != 1)
                throw new InvalidOperationException("Insertion fille échouée.");
        }
    }
}
