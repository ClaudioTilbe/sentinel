namespace Sentinel.Domain.Entities.Monitoring;

public class HostGroup
{
    public long Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }
}