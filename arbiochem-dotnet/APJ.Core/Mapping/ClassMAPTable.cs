using System.Data;
using System.Reflection;
using System.Text.RegularExpressions;
using Oracle.ManagedDataAccess.Client;

namespace APJ.Core.Mapping;

[AttributeUsage(AttributeTargets.Property)]
public sealed class OracleColumnAttribute(string name) : Attribute
{
    public string Name { get; } = name;
}

[AttributeUsage(AttributeTargets.Property)]
public sealed class NotMappedAttribute : Attribute;

[AttributeUsage(AttributeTargets.Class, AllowMultiple = true)]
public sealed class IgnoreMappedPropertyAttribute(string propertyName) : Attribute
{
    public string PropertyName { get; } = propertyName;
}

/// <summary>Port ciblé des opérations APJ getNomTable/getTuppleID/getAttributIDName et CRUD.</summary>
public abstract class ClassMAPTable
{
    protected ClassMAPTable(string nomTable) => NomTable = Identifier(nomTable);
    public string NomTable { get; }
    public abstract string? GetTuppleID();
    public virtual string GetAttributIDName() => "ID";

    private static string Identifier(string value) => Regex.IsMatch(value, "^[A-Za-z][A-Za-z0-9_]*$")
        ? value.ToUpperInvariant() : throw new ArgumentException("Identifiant Oracle invalide.");

    private static (PropertyInfo Property, string Column)[] Columns(Type type) => type
        .GetProperties(BindingFlags.Public | BindingFlags.Instance)
        .Where(p => p.CanRead && p.CanWrite && p.GetCustomAttribute<NotMappedAttribute>() is null)
        .Where(p => !type.GetCustomAttributes<IgnoreMappedPropertyAttribute>()
            .Any(a => a.PropertyName.Equals(p.Name, StringComparison.OrdinalIgnoreCase)))
        .Select(p => (Property: p, Column: Identifier(p.GetCustomAttribute<OracleColumnAttribute>()?.Name ?? p.Name)))
        .ToArray();

    private static OracleParameter Parameter(string name, object? value) =>
        new(name, value ?? DBNull.Value);

    public virtual async Task<int> InsertAsync(OracleConnection connection, OracleTransaction transaction,
        CancellationToken cancellationToken = default)
    {
        var columns = Columns(GetType());
        var names = string.Join(",", columns.Select(c => c.Column));
        var placeholders = string.Join(",", columns.Select((_, i) => $":p{i}"));
        using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.BindByName = true;
        command.CommandText = $"INSERT INTO {NomTable} ({names}) VALUES ({placeholders})";
        for (int i = 0; i < columns.Length; i++)
            command.Parameters.Add(Parameter($"p{i}", columns[i].Property.GetValue(this)));
        return await command.ExecuteNonQueryAsync(cancellationToken);
    }

    public virtual async Task<int> UpdateAsync(OracleConnection connection, OracleTransaction transaction,
        CancellationToken cancellationToken = default)
    {
        var key = Identifier(GetAttributIDName());
        var columns = Columns(GetType()).Where(c => c.Column != key).ToArray();
        using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.BindByName = true;
        command.CommandText = $"UPDATE {NomTable} SET {string.Join(",", columns.Select((c, i) => $"{c.Column}=:p{i}"))} WHERE {key}=:id";
        for (int i = 0; i < columns.Length; i++)
            command.Parameters.Add(Parameter($"p{i}", columns[i].Property.GetValue(this)));
        command.Parameters.Add(Parameter("id", GetTuppleID()));
        return await command.ExecuteNonQueryAsync(cancellationToken);
    }

    public virtual async Task<int> DeleteAsync(OracleConnection connection, OracleTransaction transaction,
        CancellationToken cancellationToken = default)
    {
        using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.BindByName = true;
        command.CommandText = $"DELETE FROM {NomTable} WHERE {Identifier(GetAttributIDName())}=:id";
        command.Parameters.Add(Parameter("id", GetTuppleID()));
        return await command.ExecuteNonQueryAsync(cancellationToken);
    }

    public static async Task<IReadOnlyList<T>> SearchAsync<T>(OracleConnection connection,
        IReadOnlyDictionary<string, object?> criteria, CancellationToken cancellationToken = default)
        where T : ClassMAPTable, new()
    {
        var sample = new T();
        var columns = Columns(typeof(T));
        var mapped = columns.ToDictionary(c => c.Property.Name, c => c.Column, StringComparer.OrdinalIgnoreCase);
        using var command = connection.CreateCommand();
        command.BindByName = true;
        var filters = new List<string>();
        int index = 0;
        foreach (var criterion in criteria)
        {
            if (!mapped.TryGetValue(criterion.Key, out var column))
                throw new ArgumentException($"Critère non mappé : {criterion.Key}");
            filters.Add($"{column}=:p{index}");
            command.Parameters.Add(Parameter($"p{index++}", criterion.Value));
        }
        command.CommandText = $"SELECT {string.Join(",", columns.Select(c => c.Column))} FROM {sample.NomTable}"
            + (filters.Count == 0 ? "" : " WHERE " + string.Join(" AND ", filters));
        var result = new List<T>();
        using var reader = await command.ExecuteReaderAsync(cancellationToken);
        while (await reader.ReadAsync(cancellationToken))
        {
            var item = new T();
            for (int i = 0; i < columns.Length; i++)
            {
                if (reader.IsDBNull(i)) continue;
                var type = Nullable.GetUnderlyingType(columns[i].Property.PropertyType) ?? columns[i].Property.PropertyType;
                var value = reader.GetValue(i);
                columns[i].Property.SetValue(item, Convert.ChangeType(value, type));
            }
            result.Add(item);
        }
        return result;
    }
}
