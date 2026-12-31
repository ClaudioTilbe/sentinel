namespace Sentinel.Domain.Entities.Security;

public class UserRole
{
    public long UserId { get; set; }

    public long RoleId { get; set; }

    public DateTime AssignedAtUtc { get; set; }
}