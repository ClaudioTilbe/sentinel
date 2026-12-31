namespace Sentinel.Domain.Enums.Topology;

public enum InterfaceOperationalStatus
{
    Unknown = 0,
    Up = 1,
    Down = 2,
    Testing = 3,
    Dormant = 4,
    NotPresent = 5,
    LowerLayerDown = 6,
    Other = 7
}