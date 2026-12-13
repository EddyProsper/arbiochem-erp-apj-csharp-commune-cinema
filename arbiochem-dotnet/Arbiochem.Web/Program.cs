using Arbiochem.Cinema.Services;
using Arbiochem.Commune.Services;
using Microsoft.AspNetCore.Authentication.Cookies;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllersWithViews();
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.Cookie.Name = "ArbiochemCinema";
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Lax;
        options.LoginPath = "/cinema/connexion";
        options.AccessDeniedPath = "/cinema/connexion";
        options.ExpireTimeSpan = TimeSpan.FromHours(4);
    })
    .AddCookie("CommuneCookie", options =>
    {
        options.Cookie.Name = "ArbiochemCommune";
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Strict;
        options.LoginPath = "/commune/acces-erp";
        options.AccessDeniedPath = "/commune/acces-erp";
        options.ExpireTimeSpan = TimeSpan.FromHours(4);
    });
builder.Services.AddScoped<CinemaService>(_ => new CinemaService(
    builder.Configuration["APJ_ORACLE_CONNECTION"] ?? string.Empty));
builder.Services.AddScoped<CommuneService>(_ => new CommuneService(
    builder.Configuration["APJ_ORACLE_CONNECTION"] ?? string.Empty));

var app = builder.Build();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseRouting();

app.UseAuthentication();
app.UseAuthorization();

app.MapStaticAssets();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}")
    .WithStaticAssets();


app.Run();
