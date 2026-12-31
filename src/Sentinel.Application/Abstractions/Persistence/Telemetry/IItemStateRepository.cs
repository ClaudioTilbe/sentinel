using Sentinel.Domain.Entities.Telemetry;
using Sentinel.Domain.Enums.Telemetry;

namespace Sentinel.Application.Abstractions.Persistence.Telemetry;

public interface IItemStateRepository
{
    Task<ItemState?> GetByItemIdAsync(
        long itemId,
        CancellationToken cancellationToken = default);

    Task UpsertAsync(
        long itemId,
        DateTime checkAtUtc,
        ItemStatus status,
        double? value,
        string? error,
        CancellationToken cancellationToken = default);
}