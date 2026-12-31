namespace Sentinel.Application.Common.Models;

public sealed class PagedResult<T>
{
    public IReadOnlyList<T> Items { get; init; } = Array.Empty<T>();

    public long TotalCount { get; init; }

    public int PageNumber { get; init; }

    public int PageSize { get; init; }

    public long TotalPages =>
        PageSize > 0
            ? TotalCount / PageSize
                + (TotalCount % PageSize == 0 ? 0 : 1)
            : 0;

    public bool HasPreviousPage =>
        PageNumber > 1;

    public bool HasNextPage =>
        PageNumber < TotalPages;
}