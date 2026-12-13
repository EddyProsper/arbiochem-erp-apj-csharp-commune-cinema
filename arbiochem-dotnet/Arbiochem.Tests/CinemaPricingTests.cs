using Arbiochem.Cinema.Models;
using Arbiochem.Cinema.Services;

namespace Arbiochem.Tests;

public class CinemaPricingTests
{
    [Fact]
    public void TarifDateConserveLePrixAnterieur()
    {
        var tarifs = new[] {
            new TariffVersion("F", "A", new DateTime(2026, 11, 16), 15_000m),
            new TariffVersion("F", "A", new DateTime(2026, 11, 20), 20_000m)
        };
        Assert.Equal(15_000m, CinemaPricing.PrixAlaDate(tarifs, "F", "A", new DateTime(2026, 11, 19)));
        Assert.Equal(20_000m, CinemaPricing.PrixAlaDate(tarifs, "F", "A", new DateTime(2026, 11, 21)));
    }

    [Fact]
    public void CinqCOffrentUneSeuleDSurDeux()
    {
        var places = Enumerable.Range(1, 5).Select(n => new PlaceTarifee($"C{n}", "C", n, 40_000m))
            .Concat(Enumerable.Range(1, 2).Select(n => new PlaceTarifee($"D{n}", "D", n, 50_000m)))
            .ToList();
        CinemaPricing.AppliquerRemises(places, [new RemiseCinema("S", "C", 5, "D", 1, 100m)]);
        Assert.Equal(0m, places.Single(x => x.Id == "D1").PrixApplique);
        Assert.Equal(50_000m, places.Single(x => x.Id == "D2").PrixApplique);
        Assert.Equal(250_000m, places.Sum(x => x.PrixApplique));
    }

    [Fact]
    public void QuatreADonnentUneSeuleBMoinsCinquantePourCent()
    {
        var places = Enumerable.Range(1, 4).Select(n => new PlaceTarifee($"A{n}", "A", n, 10_000m))
            .Concat(Enumerable.Range(1, 5).Select(n => new PlaceTarifee($"B{n}", "B", n, 20_000m)))
            .ToList();
        CinemaPricing.AppliquerRemises(places, [new RemiseCinema("S", "A", 4, "B", 1, 50m)]);
        Assert.Equal(10_000m, places.Single(x => x.Id == "B1").PrixApplique);
        Assert.All(places.Where(x => x.Id is "B2" or "B3" or "B4" or "B5"), x => Assert.Equal(20_000m, x.PrixApplique));
    }

    [Fact]
    public void UnePlaceNeRecoitPasDeuxRemises()
    {
        var places = new List<PlaceTarifee> {
            new("A1", "A", 1, 10_000m), new("B1", "B", 1, 20_000m),
            new("C1", "C", 1, 40_000m)
        };
        CinemaPricing.AppliquerRemises(places, [
            new RemiseCinema("S", "A", 1, "C", 1, 100m, "REM2"),
            new RemiseCinema("S", "B", 1, "C", 1, 50m, "REM1")
        ]);
        Assert.Equal(0m, places.Single(x => x.Id == "C1").PrixApplique);
    }
}
