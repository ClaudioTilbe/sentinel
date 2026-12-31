using Sentinel.Domain.Entities.Monitoring;

namespace Sentinel.Application.Abstractions.Persistence.Monitoring;

public interface IItemRepository
{
    Task<Item> CreateAsync(
        Item item,
        CancellationToken cancellationToken = default);

    Task<Item?> GetByIdAsync(
        long id,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Item>> GetByHostIdAsync(
        long hostId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Item>> GetEnabledAsync(
        CancellationToken cancellationToken = default);

    Task UpdateAsync(
        Item item,
        CancellationToken cancellationToken = default);

    Task EnableAsync(
        long id,
        CancellationToken cancellationToken = default);

    Task DisableAsync(
        long id,
        CancellationToken cancellationToken = default);
}