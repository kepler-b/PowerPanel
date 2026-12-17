
using System.Net;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace PowerPanel.Security;

/// <summary>
/// Manages the application's HTTPS certificate.
/// Loads an existing certificate or generates and stores a new self-signed certificate.
/// </summary>
internal static class CertificateManager
{
    /// <summary>
    /// Gets the path to the PKCS#12 certificate file
    /// located in the application directory.
    /// </summary>
    private static readonly string CertificatePath =
        Path.Combine(AppContext.BaseDirectory, "certificate.pfx");

    /// <summary>
    /// Loads the existing HTTPS certificate or creates a new self-signed certificate.
    /// The generated certificate includes the local hostname as a Subject Alternative Name
    /// and is valid for five years.
    /// </summary>
    /// <returns>The loaded or newly generated X.509 certificate.</returns>
    public static X509Certificate2 GetOrCreate()
    {
        if (File.Exists(CertificatePath))
        {
            return X509CertificateLoader.LoadPkcs12FromFile(
                CertificatePath,
                password: null);
        }

        var hostname = Dns.GetHostName();

        using var rsa = RSA.Create(2048);

        var request = new CertificateRequest(
            $"CN={hostname}",
            rsa,
            HashAlgorithmName.SHA256,
            RSASignaturePadding.Pkcs1);

        request.CertificateExtensions.Add(
            new X509BasicConstraintsExtension(false, false, 0, false));

        request.CertificateExtensions.Add(
            new X509KeyUsageExtension(
                X509KeyUsageFlags.DigitalSignature |
                X509KeyUsageFlags.KeyEncipherment,
                false));

        var san = new SubjectAlternativeNameBuilder();
        san.AddDnsName(hostname);

        request.CertificateExtensions.Add(san.Build());

        var eku = new OidCollection
        {
            new Oid("1.3.6.1.5.5.7.3.1")
        };

        request.CertificateExtensions.Add(
            new X509EnhancedKeyUsageExtension(eku, false));

        using var certificate = request.CreateSelfSigned(
            DateTimeOffset.UtcNow.AddMinutes(-5),
            DateTimeOffset.UtcNow.AddYears(5));

        File.WriteAllBytes(
            CertificatePath,
            certificate.Export(X509ContentType.Pfx));
        
        File.SetUnixFileMode(
            CertificatePath,
            UnixFileMode.UserRead | UnixFileMode.UserWrite);

        return X509CertificateLoader.LoadPkcs12FromFile(
            CertificatePath,
            password: null);
    }
}
