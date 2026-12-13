using System.Net;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;

namespace Arbiochem.Web.Controllers;

[Route("cinema")]
public sealed class CinemaSsoController(IConfiguration configuration) : Controller
{
    [HttpGet("connexion")]
    public IActionResult Connexion() => Content(
        "Ouvrez le module Cinéma depuis le menu de l'ERP Arbiochem après connexion.", "text/plain; charset=utf-8");

    [HttpGet("sso")]
    public async Task<IActionResult> Sso(string? user, long exp, string? sig, string? view)
    {
        if (HttpContext.Connection.RemoteIpAddress is not { } ip || !IPAddress.IsLoopback(ip))
            return Forbid();
        var secret = configuration["CINEMA_SSO_SECRET"];
        if (string.IsNullOrWhiteSpace(secret) || secret.Length < 32 ||
            string.IsNullOrWhiteSpace(user) || user.Length > 100 || user.Contains('|') ||
            string.IsNullOrWhiteSpace(sig) || sig.Length != 64)
            return Unauthorized();
        var now = DateTimeOffset.UtcNow.ToUnixTimeSeconds();
        if (exp < now || exp > now + 300) return Unauthorized();
        byte[] expected;
        using (var hmac = new HMACSHA256(Encoding.UTF8.GetBytes(secret)))
            expected = hmac.ComputeHash(Encoding.UTF8.GetBytes($"{user}|{exp}"));
        byte[] actual;
        try { actual = Convert.FromHexString(sig); }
        catch (FormatException) { return Unauthorized(); }
        if (!CryptographicOperations.FixedTimeEquals(expected, actual)) return Unauthorized();

        var identity = new ClaimsIdentity(
            [new Claim(ClaimTypes.NameIdentifier, user), new Claim(ClaimTypes.Name, user)],
            CookieAuthenticationDefaults.AuthenticationScheme);
        await HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(identity), new AuthenticationProperties { IsPersistent = false });
        return LocalRedirect(view == "admin" ? "/cinema/admin" : "/cinema");
    }
}
