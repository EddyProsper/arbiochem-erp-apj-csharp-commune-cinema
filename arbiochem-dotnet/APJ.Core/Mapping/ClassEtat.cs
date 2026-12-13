using Oracle.ManagedDataAccess.Client;

namespace APJ.Core.Mapping;

/// <summary>Le Java ClassEtat hérite de ClassUser ; ce port conserve les états utiles au cinéma.</summary>
public abstract class ClassEtat(string nomTable) : ClassMAPTable(nomTable)
{
    public int Etat { get; set; } = 1;
    public virtual void ControlerVisa() { }
    public virtual void ControlerAnnulationVisa() { }

    public async Task ValiderAsync(OracleConnection connection, OracleTransaction transaction,
        CancellationToken cancellationToken = default)
    {
        if (Etat != 1) throw new InvalidOperationException("Seul un document à l'état 1 peut être validé.");
        ControlerVisa();
        Etat = 11;
        if (await UpdateAsync(connection, transaction, cancellationToken) != 1)
            throw new InvalidOperationException("Validation impossible : document introuvable.");
    }
}
