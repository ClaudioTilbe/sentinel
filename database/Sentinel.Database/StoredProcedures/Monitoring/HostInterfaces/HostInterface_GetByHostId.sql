CREATE PROCEDURE [monitoring].[HostInterface_GetByHostId]
    @HostId BIGINT,
    @InterfaceType INT = NULL,
    @IsPrimary BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @InterfaceType IS NOT NULL
        AND @InterfaceType NOT IN (1, 2, 3, 4, 5)
        THROW 51012, 'Invalid interface type.', 1;

    SELECT
        [Id],
        [HostId],
        [CredentialId],
        [Address],
        [Port],
        [InterfaceType],
        [IsPrimary]
    FROM [monitoring].[HostInterfaces]
    WHERE [HostId] = @HostId
        AND
        (
            @InterfaceType IS NULL
            OR [InterfaceType] = @InterfaceType
        )
        AND
        (
            @IsPrimary IS NULL
            OR [IsPrimary] = @IsPrimary
        )
    ORDER BY
        [InterfaceType],
        [IsPrimary] DESC,
        [Id];
END;
GO