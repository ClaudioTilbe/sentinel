using Sentinel.Domain.Entities.Monitoring;

namespace Sentinel.Application.Abstractions.Persistence.Monitoring;

public interface IHostInterfaceRepository
{
    Task<HostInterface> CreateAsync(HostInterface hostInterface, CancellationToken cancellationToken = default);

    Task<HostInterface?> GetByIdAsync(long id, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<HostInterface>> GetByHostIdAsync(long hostId, CancellationToken cancellationToken = default);

    Task UpdateAsync(HostInterface hostInterface, CancellationToken cancellationToken = default);

    Task SetPrimaryAsync(long id, CancellationToken cancellationToken = default);

    Task DeleteAsync(long id, CancellationToken cancellationToken = default);

}