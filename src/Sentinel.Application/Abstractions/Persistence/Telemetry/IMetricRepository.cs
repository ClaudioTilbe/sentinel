using Sentinel.Application.Common.Models;
using Sentinel.Domain.Entities.Telemetry;

namespace Sentinel.Application.Abstractions.Persistence.Telemetry;

public interface IMetricRepository
{
    Task<PagedResult<MetricValue>> GetHistoryAsync(
        long itemId,
        DateTime fromUtc,
        DateTime toUtc,
        int pageNumber = 1,
        int pageSize = 1000,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<MetricValue>> GetLatestAsync(
        long itemId,
        int count = 1,
        CancellationToken cancellationToken = default);
}