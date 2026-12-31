using Sentinel.Domain.Entities.Monitoring;

namespace Sentinel.Application.Abstractions.Persistence.Monitoring;

public interface IHostRepository
{
    Task<Host> CreateAsync(Host host, CancellationToken cancellationToken = default);

    Task<Host?> GetByIdAsync(long id, CancellationToken cancellationToken = default);

    Task<Host?> GetByNameAsync(string name, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Host>> GetAllAsync(CancellationToken cancellationToken = default);

    Task UpdateAsync(Host host, CancellationToken cancellationToken = default);

    Task EnableAsync(long id, CancellationToken cancellationToken = default);

    Task DisableAsync(long id, CancellationToken cancellationToken = default);

}