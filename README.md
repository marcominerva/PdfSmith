# PDF Smith

A powerful REST API service that generates PDF documents from dynamic HTML templates or Markdown content. PDF Smith supports multiple template engines, offers flexible PDF configuration options, and provides secure API key-based authentication with rate limiting.

[![CodeQL](https://github.com/marcominerva/PdfSmith/actions/workflows/github-code-scanning/codeql/badge.svg)](https://github.com/marcominerva/PdfSmith/actions/workflows/github-code-scanning/codeql)
[![Lint Code Base](https://github.com/marcominerva/PdfSmith/actions/workflows/linter.yml/badge.svg)](https://github.com/marcominerva/PdfSmith/actions/workflows/linter.yml)
[![Copilot](https://github.com/marcominerva/PdfSmith/actions/workflows/copilot-swe-agent/copilot/badge.svg)](https://github.com/marcominerva/PdfSmith/actions/workflows/copilot-swe-agent/copilot)
[![Deploy on Azure](https://github.com/marcominerva/PdfSmith/actions/workflows/deploy.yml/badge.svg)](https://github.com/marcominerva/PdfSmith/actions/workflows/deploy.yml)

## 🚀 Features

- **Dynamic PDF Generation**: Create PDFs from HTML templates or Markdown content with dynamic data injection
- **Markdown Support**: Automatic detection and conversion of Markdown content to HTML before PDF rendering
- **Multiple Template Engines**: Support for Razor, Scriban, and Handlebars template engines
- **Flexible PDF Options**: Configure page size, orientation, margins, and more
- **API Key Authentication**: Secure access with subscription-based API keys
- **Rate Limiting**: Configurable request limits per subscription
- **Localization Support**: Multi-language template rendering
- **Time Zone Support**: Correct handling and conversion of dates/times based on the user's specified time zone
- **OpenAPI Documentation**: Built-in Swagger documentation

## 📋 Table of Contents

- [Installation](#️-installation)
- [Deploying to Azure App Service](#deploying-to-azure-app-service)
- [Authentication](#-authentication)
- [API Reference](#-api-reference)
- [Template Engines](#-template-engines)
- [Markdown Support](#-markdown-support)
- [PDF Configuration](#-pdf-configuration)
- [Time Zone Support](#-time-zone-support)
- [Usage Examples](#-usage-examples)
- [Error Handling](#️-error-handling)
- [Rate Limiting](#️-rate-limiting)
- [Configuration](#️-configuration)

## 🛠️ Installation

### Prerequisites

- .NET 11.0 SDK
- Chromium browser (automatically installed via Playwright)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/marcominerva/PdfSmith.git
cd PdfSmith
```

2. Build the solution:
 
```bash
dotnet build
```

3. Configure your database connection in `appsettings.json`:

```json
{
  "ConnectionStrings": {
    "SqlConnection": "your-connection-string-here"
  }
}
```

4. Run the application:

```bash
dotnet run --project src/PdfSmith
```

The API will be available at `https://localhost:7226` (or your configured port).

## Deploying to Azure App Service

The [standard deployment workflow](.github/workflows/deploy.yml) publishes a self-contained .NET 11 build for Linux x64 and ZIP-deploys it to the code-based App Service using the `AZURE_WEBAPP_PUBLISH_PROFILE` secret. It runs on pushes to `master` that change `src/`, or on manual dispatch. It does not build a Docker image or change the App Service Startup Command.

### Distroless deployment (manual)

[Deploy distroless container on Azure](.github/workflows/deploy-container.yml) uses the root [Dockerfile](Dockerfile) and runs only when started manually. The final stage uses the official .NET 11 Ubuntu 26.04 Chiseled `extra` ASP.NET Core image, with ICU and time zone data. Chisel adds the Chromium libraries and fonts prepared in an intermediate stage; the final image has no shell or package manager. No browser or OS packages are installed at startup. SQL Server remains external, and local development still installs Chromium on startup as before.

Run with `deploy` unchecked first: the workflow checks the runtime and renders a PDF with Liberation Serif in the final image, without network access and as a non-root user. To push the `distroless-<commit SHA>` tag to Azure Container Registry (ACR) and update App Service, complete the setup below and then run from `master` with `deploy` checked.

#### One-time container setup

1. Create or select an ACR registry. Set up [OIDC federation for GitHub Actions](https://learn.microsoft.com/azure/app-service/deploy-container-github-action#generate-deployment-credentials) restricted to this repository's `master` branch. Grant that identity read access to the registry resource, permission to push images, and permission to update the App Service container.
2. Configure the `pdfsmith` Linux App Service in [sitecontainers mode](https://learn.microsoft.com/azure/app-service/configure-sidecar) with a main container named `pdfsmith` on port `8080`. Configure the main container to pull from ACR with an App Service managed identity that has pull access. Clear the old **Startup Command** so the image entry point is used. Do not place database credentials in the image or in the workflow.
3. Retain the existing SQL connection string in App Service, or set the `ConnectionStrings__SqlConnection` app setting for the external database. Verify network access and that the configured database identity can run the application's startup migrations. Preserve any other existing production app settings.
4. In GitHub Actions, set the secrets `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID` and the repository variables `AZURE_ACR_NAME` (registry resource name) and `AZURE_RESOURCE_GROUP` (web app resource group). If the main container has another name, set `AZURE_WEBAPP_CONTAINER_NAME`.

After deploying the container, check `/healthz/ready` and send an authenticated request to `/api/pdf`. The two workflows require different App Service modes: if you convert the existing app to custom container mode, the ZIP workflow does not switch it back to code mode. Use a separate App Service for container testing if the existing app must keep receiving automatic ZIP deployments.

## 🔐 Authentication

PdfSmith uses API key authentication with subscription-based access control.

### API Key Setup

1. Include your API key in the request header:
```
x-api-key: your-api-key-here
```

2. Each subscription has configurable rate limits:
   - **Requests per window**: Number of allowed requests
   - **Window duration**: Time window in minutes
   - **Validity period**: API key expiration dates

### Default Administrator Account

A default administrator account is created automatically with the following configuration:

- Username: Set via `AppSettings:AdministratorUserName`
- API Key: Set via `AppSettings:AdministratorApiKey`
- Default limits: 10 requests per minute

## 📚 API Reference

### Generate PDF

**Endpoint:** `POST /api/pdf`

**Headers:**

- `x-api-key`: Your API key (required)
- `Accept-Language`: Language preference (optional, e.g., "en-US", "it-IT")
- `x-time-zone`: The IANA time zone identifier to handle different time zones (optional, if not present UTC will be used)

**Request Body:**

```json
{
  "template": "HTML template string",
  "model": {
    "key": "value",
    "nested": {
      "data": "structure"
    }
  },
  "templateEngine": "razor",
  "fileName": "document.pdf",
  "options": {
    "pageSize": "A4",
    "orientation": "Portrait",
    "margin": {
      "top": "2.5cm",
      "bottom": "2cm",
      "left": "2cm",
      "right": "2cm"
    }
  }
}
```

**Response:**

- **Content-Type:** `application/pdf`
- **Content-Disposition:** `attachment; filename="document.pdf"`
- **Body:** PDF file binary data

## 🎨 Template Engines

PdfSmith supports three powerful template engines:

### Razor Template Engine

Razor provides C#-based templating with full programming capabilities.

**Key:** `razor`

**Example:**

```html
<html>
<body>
    <h1>Hello @Model.Name!</h1>
    <p>Order Date: @Model.Date.ToString("dd/MM/yyyy")</p>
    <ul>
    @foreach(var item in Model.Items)
    {
        <li>@item.Name - @item.Price.ToString("C")</li>
    }
    </ul>
    <p>Total: @Model.Total.ToString("C")</p>
</body>
</html>
```

### Scriban Template Engine

Scriban is a fast, powerful, safe, and lightweight text templating language.

**Key:** `scriban`

**Example:**

```html
<html>
<body>
    <h1>Hello {{ Model.Name }}!</h1>
    <p>Order Date: {{ Model.Date | date.to_string '%d/%m/%Y' }}</p>
    <ul>
    {{- for item in Model.Items }}
        <li>{{ item.Name }} - {{ item.Price | object.format "C" }}</li>
    {{- end }}
    </ul>
    <p>Total: {{ Model.Total | object.format "C" }}</p>
</body>
</html>
```

### Handlebars Template Engine

Handlebars provides logic-less templates with a designer-friendly syntax, ideal for collaborative development workflows.

**Key:** `handlebars`

**Example:**

```html
<html>
<body>
    <h1>Hello {{Model.Name}}!</h1>
    <p>Order Date: {{[DateTime.Format] Model.Date "dd/MM/yyyy"}}</p>
    <ul>
    {{#each Model.Items}}
        <li>{{Name}} - {{Format Price "C"}}</li>
    {{/each}}
    </ul>
    <p>Total: {{Format Model.Total "C"}}</p>
</body>
</html>
```

**Available Helpers:**

The following helper categories from [Handlebars.Net.Helpers](https://github.com/Handlebars-Net/Handlebars.Net.Helpers/tree/master/src/Handlebars.Net.Helpers/Helpers) are enabled. Category prefixes are disabled, except for the `DateTime.*` helpers whose registered names explicitly include the category.

- **Boolean:** `And`, `Equal`, `LogicalAnd`, `LogicalOr`, `LogicalXor`, `Not`, `NotEqual`, `Or`
- **Date and time:** `Now`, `UtcNow`, `DateTime.Format`, `DateTime.Parse`, `DateTime.ParseExact`, `DateTime.Add`, `DateTime.AddYears`, `DateTime.AddMonths`, `DateTime.AddDays`, `DateTime.AddHours`, `DateTime.AddMinutes`, `DateTime.AddSeconds`, `DateTime.AddMilliseconds`, `DateTime.AddTicks`
- **Math:** `Abs`, `Add`, `Avg`, `Ceiling`, `Divide`, `Equal`, `Floor`, `GreaterThan`, `GreaterThanEqual`, `LessThan`, `LessThanEqual`, `Max`, `Min`, `Minus`, `Modulo`, `Multiply`, `NotEqual`, `Plus`, `Power`, `Round`, `Sign`, `Sqrt`, `Subtract`, `Times`
- **String:** `Append`, `Base64Decode`, `Base64Encode`, `Camelcase`, `Capitalize`, `Coalesce`, `Concat`, `Contains`, `Ellipsis`, `Equal`, `Equals`, `First`, `Format`, `FormatAsString`, `HtmlDecode`, `HtmlEncode`, `IsNotNullOrEmpty`, `IsNotNullOrWhiteSpace`, `IsNullOrEmpty`, `IsNullOrWhiteSpace`, `IsString`, `Join`, `Last`, `Lowercase`, `NotEqual`, `NotEquals`, `PadLeft`, `PadRight`, `Pascalcase`, `Prepend`, `Remove`, `Repeat`, `Replace`, `Reverse`, `Split`, `StartsWith`, `Substring`, `Titlecase`, `ToWrappedString`, `Trim`, `TrimEnd`, `TrimStart`, `Truncate`, `Uppercase`

Helper names are case-insensitive. Use square brackets around names containing a dot, such as `[DateTime.Format]`.

**Formatting Examples:**

```handlebars
Date: {{[DateTime.Format] Model.Date "dd/MM/yyyy"}}
Current date: {{[DateTime.Format] (Now) "dd/MM/yyyy"}}
Number rounded to two decimal places: {{Format Model.Value "N2"}}
Currency: {{Format Model.Amount "C"}}
```

> [!NOTE]
> `Round` rounds to the nearest integer. Use `Format` with `N2` to display a numeric value rounded to two decimal places. Helpers passed as arguments must use subexpression syntax, such as `(Now)`, and quoted values such as `"5.2"` are strings rather than numbers.

> [!IMPORTANT]
> For every template engine, model values must be referenced from the `Model` root object. Property names in template expressions are case-sensitive and must use PascalCase, even when the corresponding properties in the request's JSON `model` object use camelCase.

## 📝 Markdown Support

PdfSmith automatically detects whether the rendered template output is Markdown content and converts it to HTML before generating the PDF. This means you can write your templates using Markdown syntax instead of HTML, and PdfSmith will handle the conversion seamlessly.

### How It Works

1. After the template engine renders the template with the provided model, PdfSmith inspects the output.
2. If the output contains common Markdown patterns (headings, lists, links, emphasis, etc.) and does not start with HTML block-level tags, it is identified as Markdown.
3. The Markdown content is then converted to HTML using the [Markdig](https://github.com/xoofx/markdig) library with advanced extensions enabled.
4. The resulting HTML is used for PDF generation.

### Example

```json
{
  "template": "# Hello @Model.Name!\n\nThis is a **Markdown** template.\n\n- Item 1\n- Item 2\n- Item 3\n\n> Generated on @Model.Date.ToString(\"dd/MM/yyyy\")",
  "model": {
    "Name": "World",
    "Date": "2025-01-15T00:00:00"
  },
  "templateEngine": "razor"
}
```

The Markdown content is automatically detected and converted to HTML, producing a well-formatted PDF with headings, bold text, lists, and blockquotes.

> **Note:** If your template output starts with HTML block-level tags (such as `<html>`, `<div>`, `<table>`, etc.), it will be treated as HTML and no Markdown conversion will occur. This ensures backward compatibility with existing HTML templates.

## 📄 PDF Configuration

### Page Size Options

- Standard sizes: `"A4"`, `"A3"`, `"A5"`, `"Letter"`, `"Legal"`
- Custom sizes: `"210mm x 297mm"` or `"8.5in x 11in"`

### Orientation

- `"Portrait"` (default)
- `"Landscape"`

### Margins

Configure margins using CSS units:

```json
{
  "margin": {
    "top": "2.5cm",
    "bottom": "2cm", 
    "left": "2cm",
    "right": "2cm"
  }
}
```

Supported units: `mm`, `cm`, `in`, `px`, `pt`, `pc`

## 🕒 Time Zone Support

When generating PDFs that include dates and times, it is important to ensure that these values are represented in the correct time zone for the end user. By default, .NET's `DateTime.Now` returns the server's local time, which may not match the user's intended time zone. Similarly, when converting or displaying dates from the input model, the correct time zone context is essential to avoid confusion or errors in generated documents.

**PdfSmith** allows clients to specify the desired time zone using the `x-time-zone` HTTP header (with an [IANA time zone identifier](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones)). If this header is not provided, UTC is used by default. This ensures that:

- All date and time values (such as those produced by `DateTime.Now` or parsed from the model) are converted and rendered according to the specified time zone.
- Templates using date/time expressions (e.g., `@Model.Date`, `date.now`, or similar) will reflect the correct local time for the user, not just the server.
- Consistency is maintained across different users and regions, especially for time-sensitive documents like invoices, reports, or logs.

## 💡 Usage Examples

### Basic PDF Generation

```csharp
using System.Net.Http.Json;
using PdfSmith.Shared.Models;

var httpClient = new HttpClient();
httpClient.DefaultRequestHeaders.Add("x-api-key", "your-api-key");
httpClient.DefaultRequestHeaders.Add("x-time-zone", "Europe/Rome")

var request = new PdfGenerationRequest(
    template: "<html><body><h1>Hello @Model.Name!</h1></body></html>",
    model: new { Name = "John Doe" },
    templateEngine: "razor"
);

var response = await httpClient.PostAsJsonAsync("https://localhost:7226/api/pdf", request);
var pdfBytes = await response.Content.ReadAsByteArrayAsync();
await File.WriteAllBytesAsync("output.pdf", pdfBytes);
```

### Advanced PDF with Custom Options

```csharp
var request = new PdfGenerationRequest(
    template: htmlTemplate,
    model: orderData,
    options: new PdfOptions
    {
        PageSize = "A4",
        Orientation = PdfOrientation.Portrait,
        Margin = new PdfMargin(
            Top: "50mm",
            Bottom: "30mm", 
            Left: "25mm",
            Right: "25mm"
        )
    },
    templateEngine: "razor",
    fileName: "invoice.pdf"
);
```

### Invoice Generation Example with Razor Template

```csharp
var order = new
{
    CustomerName = "Acme Corp",
    Date = DateTime.Now,
    InvoiceNumber = "INV-2024-001",
    Items = new[]
    {
        new { Name = "Product A", Quantity = 2, Price = 29.99m },
        new { Name = "Product B", Quantity = 1, Price = 49.99m }
    },
    Total = 109.97m
};

var razorTemplate = """
<html>
<head>
    <style>
        body { font-family: Arial, sans-serif; }
        .header { text-align: center; margin-bottom: 30px; }
        .invoice-details { margin-bottom: 20px; }
        table { width: 100%; border-collapse: collapse; }
        th, td { padding: 10px; text-align: left; border-bottom: 1px solid #ddd; }
        .total { font-weight: bold; text-align: right; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Invoice</h1>
        <p>Invoice #@Model.InvoiceNumber</p>
    </div>
    
    <div class="invoice-details">
        <p><strong>Customer:</strong> @Model.CustomerName</p>
        <p><strong>Date:</strong> @Model.Date.ToString("dd/MM/yyyy")</p>
    </div>
    
    <table>
        <thead>
            <tr>
                <th>Item</th>
                <th>Quantity</th>
                <th>Price</th>
                <th>Total</th>
            </tr>
        </thead>
        <tbody>
            @foreach(var item in Model.Items)
            {
            <tr>
                <td>@item.Name</td>
                <td>@item.Quantity</td>
                <td>@item.Price.ToString("C")</td>
                <td>@((item.Quantity * item.Price).ToString("C"))</td>
            </tr>
            }
        </tbody>
        <tfoot>
            <tr>
                <td colspan="3" class="total">Total:</td>
                <td class="total">@Model.Total.ToString("C")</td>
            </tr>
        </tfoot>
    </table>
</body>
</html>
""";

var request = new PdfGenerationRequest(razorTemplate, order, templateEngine: "razor");
```

### Handlebars Template Example

```csharp
var order = new
{
    CustomerName = "Acme Corp",
    Date = DateTime.Now,
    InvoiceNumber = "INV-2024-001",
    Items = new[]
    {
        new { Name = "Product A", Quantity = 2, Price = 29.99m },
        new { Name = "Product B", Quantity = 1, Price = 49.99m }
    },
    Total = 109.97m
};

var handlebarsTemplate = """
<html>
<head>
    <style>
        body { font-family: Arial, sans-serif; }
        .header { text-align: center; margin-bottom: 30px; }
        .invoice-details { margin-bottom: 20px; }
        table { width: 100%; border-collapse: collapse; }
        th, td { padding: 10px; text-align: left; border-bottom: 1px solid #ddd; }
        .total { font-weight: bold; text-align: right; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Invoice</h1>
        <p>Invoice #{{Model.InvoiceNumber}}</p>
    </div>
    
    <div class="invoice-details">
        <p><strong>Customer:</strong> {{Model.CustomerName}}</p>
        <p><strong>Date:</strong> {{[DateTime.Format] Model.Date "dd/MM/yyyy"}}</p>
    </div>

    <table>
        <thead>
            <tr>
                <th>Item</th>
                <th>Quantity</th>
                <th>Price</th>
                <th>Total</th>
            </tr>
        </thead>
        <tbody>
            {{#each Model.Items}}
            <tr>
                <td>{{Name}}</td>
                <td>{{Quantity}}</td>
                <td>{{Format Price "C"}}</td>
                <td>{{Format (Multiply Price Quantity) "C"}}</td>
            </tr>
            {{/each}}
        </tbody>
        <tfoot>
            <tr>
                <td colspan="3" class="total">Total:</td>
                <td class="total">{{Format Model.Total "C"}}</td>
            </tr>
        </tfoot>
    </table>
</body>
</html>
""";

var request = new PdfGenerationRequest(handlebarsTemplate, order, templateEngine: "handlebars");
```

## ⚠️ Error Handling

The API returns appropriate HTTP status codes and error details:

### Common Status Codes

- **200 OK**: PDF generated successfully
- **400 Bad Request**: Invalid request data or template errors
- **401 Unauthorized**: Invalid or missing API key
- **408 Request Timeout**: Generation took longer than 30 seconds
- **429 Too Many Requests**: Rate limit exceeded
- **500 Internal Server Error**: Unexpected server error

### Error Response Format

```json
{
  "type": "https://httpstatuses.com/400",
  "title": "Bad Request",
  "status": 400,
  "detail": "Template engine 'invalid' has not been registered",
  "instance": "/api/pdf"
}
```

## 🛡️ Rate Limiting

Rate limiting is enforced per subscription:

- **Window-based limiting**: Requests are counted within specified time windows
- **Per-user limits**: Each API key has its own rate limit configuration
- **429 Response**: When limits are exceeded, includes `Retry-After` header
- **Configurable**: Administrators can set custom limits per subscription

Example rate limit headers:

```
Retry-After: 60
```

## ⚙️ Configuration

### Application Settings

Key configuration options in `appsettings.json`:

```json
{
  "ConnectionStrings": {
    "SqlConnection": "Server=.;Database=PdfSmith;Trusted_Connection=true;"
  },
  "AppSettings": {
    "AdministratorUserName": "admin",
    "AdministratorApiKey": "your-admin-api-key"
  }
}
```

### Environment Variables

- `PLAYWRIGHT_BROWSERS_PATH`: Custom path for Playwright browsers installation

### Playwright Configuration

Chromium is automatically installed via Playwright. If `PLAYWRIGHT_BROWSERS_PATH` isn't specified, browsers are installed to the default locations:

**Windows:**

```
%USERPROFILE%\AppData\Local\ms-playwright
```

**Linux:**

```
~/.cache/ms-playwright
```

**macOS:**

```
~/Library/Caches/ms-playwright
```

## 🔧 Development

### Project Structure

```
PdfSmith/
├── src/
│   ├── PdfSmith/                    # Main API project
│   ├── PdfSmith.BusinessLayer/      # Business logic and services
│   ├── PdfSmith.DataAccessLayer/    # Data access and entities
│   └── PdfSmith.Shared/             # Shared models and contracts
├── samples/
│   └── PdfSmith.Client/             # Example client application
└── README.md
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

For issues, questions, or contributions, please visit the [GitHub repository](https://github.com/marcominerva/PdfSmith).
