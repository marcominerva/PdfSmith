using Microsoft.Playwright;
using PdfSmith.HealthChecks;

namespace PdfSmith.BackgroundServices;

public class InstallPlaywrightBackgroundService(PlaywrightHealthCheck playwrightHealthCheck, IConfiguration configuration, ILogger<InstallPlaywrightBackgroundService> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (configuration.GetValue<bool>("Playwright:UsePreinstalledBrowser"))
        {
            try
            {
                using var playwright = await Playwright.CreateAsync();
                await using var browser = await playwright.Chromium.LaunchAsync(new() { Headless = true });

                await browser.CloseAsync();

                playwrightHealthCheck.Status = PlaywrightStatus.Installed;
            }
            catch (PlaywrightException ex)
            {
                logger.LogError(ex, "Could not launch the preinstalled Chromium browser");
                playwrightHealthCheck.Status = PlaywrightStatus.Error;
            }

            return;
        }

        var returnCode = -1;
        try
        {
            returnCode = Microsoft.Playwright.Program.Main(["install", "chromium"]);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error while installing Chromium");
        }

        var playwrightStatus = returnCode switch
        {
            0 => PlaywrightStatus.Installed,
            _ => PlaywrightStatus.Error
        };

        playwrightHealthCheck.Status = playwrightStatus;
    }
}