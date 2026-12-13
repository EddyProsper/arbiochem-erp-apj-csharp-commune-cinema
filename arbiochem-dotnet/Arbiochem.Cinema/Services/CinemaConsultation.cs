namespace Arbiochem.Cinema.Services;

public sealed partial class CinemaService
{
    public sealed record ReservationInfo(string Id, string IdSeance, string Film,
        string Salle, string Client, DateTime DateReservation, string Statut,
        DateTime Debut, string Places, decimal MontantReserve);

    public sealed record AchatInfo(string Id, string Film, string Client, string? IdVente,
        DateTime DateAchat, decimal Montant, string Statut, decimal Paye,
        decimal Reste, string Places, string? IdMvtCaisse);

    public IReadOnlyList<ReservationInfo> ListerReservations()
    {
        using var connection = Ouvrir();
        using var query = Command(connection, null,
            "select cr.id,cr.idseance,f.titre,sa.nom,c.nom,cr.date_reservation,cr.statut,s.date_debut," +
            "listagg(p.code,', ') within group(order by rg.ordre_affichage,p.numero)," +
            "nvl(sum(b.prix_applique),0) " +
            "from cinema_reservation cr join cinema_seance s on s.id=cr.idseance " +
            "join cinema_film f on f.id=s.idfilm join cinema_salle sa on sa.id=s.idsalle " +
            "join client c on c.id=cr.idclient left join cinema_billet b on b.idreservation=cr.id " +
            "left join cinema_place p on p.id=b.idplace left join cinema_rangee rg on rg.id=p.idrangee " +
            "group by cr.id,cr.idseance,f.titre,sa.nom,c.nom,cr.date_reservation,cr.statut,s.date_debut " +
            "order by cr.date_reservation desc");
        using var reader = query.ExecuteReader();
        var result = new List<ReservationInfo>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1),
            reader.GetString(2), reader.GetString(3), reader.GetString(4), reader.GetDateTime(5),
            reader.GetString(6), reader.GetDateTime(7), reader.IsDBNull(8) ? "" : reader.GetString(8),
            reader.GetDecimal(9)));
        return result;
    }

    public IReadOnlyList<AchatInfo> ListerAchats()
    {
        using var connection = Ouvrir();
        using var query = Command(connection, null,
            "select a.id,f.titre,c.nom,a.idvente,a.date_achat,a.montant,a.statut," +
            "nvl(v.montantpaye,0),nvl(v.montantreste,a.montant)," +
            "listagg(p.code,', ') within group(order by rg.ordre_affichage,p.numero),max(cp.idmvtcaisse) " +
            "from cinema_achat a join cinema_seance s on s.id=a.idseance join cinema_film f on f.id=s.idfilm " +
            "join client c on c.id=a.idclient left join vente_cpl v on v.id=a.idvente " +
            "left join cinema_billet b on b.idachat=a.id left join cinema_place p on p.id=b.idplace " +
            "left join cinema_rangee rg on rg.id=p.idrangee " +
            "left join (select idachat,max(idmvtcaisse) idmvtcaisse from cinema_paiement group by idachat) cp " +
            "on cp.idachat=a.id " +
            "group by a.id,f.titre,c.nom,a.idvente,a.date_achat,a.montant,a.statut," +
            "v.montantpaye,v.montantreste order by a.date_achat desc");
        using var reader = query.ExecuteReader();
        var result = new List<AchatInfo>();
        while (reader.Read()) result.Add(new(reader.GetString(0), reader.GetString(1),
            reader.GetString(2), reader.IsDBNull(3) ? null : reader.GetString(3),
            reader.GetDateTime(4), reader.GetDecimal(5), reader.GetString(6),
            reader.GetDecimal(7), reader.GetDecimal(8), reader.IsDBNull(9) ? "" : reader.GetString(9),
            reader.IsDBNull(10) ? null : reader.GetString(10)));
        return result;
    }
}
