namespace Sentinel.Domain.Entities.Templates;

public class HostTemplate
{
    public long HostId { get; set; }

    public long TemplateId { get; set; }

    public int AppliedVersion { get; set; }

    public DateTime AppliedAtUtc { get; set; }

    public DateTime? LastSyncAtUtc { get; set; }
}