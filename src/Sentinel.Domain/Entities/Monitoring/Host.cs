namespace Sentinel.Domain.Entities.Monitoring;

public class Host
{
    public long Id { get; set; }

    public long? ProxyId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string DisplayName { get; set; } = string.Empty;

    public string? Description { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }
}