using Oracle.ManagedDataAccess.Client;

namespace APJ.Core.Persistence;

public sealed class OracleUnitOfWork(string connectionString)
{
    public async Task<T> ExecuteAsync<T>(Func<OracleConnection, OracleTransaction, Task<T>> operation,
        CancellationToken cancellationToken = default)
    {
        await using var connection = new OracleConnection(connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = connection.BeginTransaction();
        try
        {
            var result = await operation(connection, transaction);
            await transaction.CommitAsync(cancellationToken);
            return result;
        }
        catch
        {
            await transaction.RollbackAsync(cancellationToken);
            throw;
        }
    }
}
