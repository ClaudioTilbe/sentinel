using Sentinel.Domain.Entities.Telemetry;

namespace Sentinel.Application.Abstractions.Persistence.Telemetry;

public interface IMetricWriter
{
    Task WriteAsync(
        IReadOnlyCollection<MetricValue> metrics,
        CancellationToken cancellationToken = default);
}