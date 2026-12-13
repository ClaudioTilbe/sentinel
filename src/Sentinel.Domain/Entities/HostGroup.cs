namespace Sentinel.Domain.Entities;

public class HostGroup
{
    public long Id { get; set; }

    public required string Name { get; set; }

    public string? Description { get; set; }
}