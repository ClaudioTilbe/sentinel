CREATE PROCEDURE [monitoring].[HostInterface_Create]
    @HostId BIGINT,
    @Address NVARCHAR(255),
    @InterfaceType INT,
    @Port INT = NULL,
    @CredentialId BIGINT = NULL,
    @IsPrimary BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Address = TRIM(@Address);

    IF @Address IS NULL OR LEN(@Address) = 0
        THROW 51011, 'Interface address is required.', 1;

    IF @InterfaceType IS NULL
        OR @InterfaceType NOT IN (1, 2, 3, 4, 5)
        THROW 51012, 'Invalid interface type.', 1;

    IF @Port IS NOT NULL
        AND @Port NOT BETWEEN 1 AND 65535
        THROW 51013, 'Invalid interface port.', 1;

    IF @InterfaceType = 1 AND @Port IS NOT NULL
        THROW 51014, 'ICMP interfaces cannot have a port.', 1;

    IF @InterfaceType = 1 AND @CredentialId IS NOT NULL
        THROW 51015, 'ICMP interfaces cannot have credentials.', 1;

    IF @IsPrimary IS NULL
        THROW 51016, 'Primary interface status is required.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[Hosts]
        WHERE [Id] = @HostId
    )
        THROW 51006, 'Host not found.', 1;

    IF @CredentialId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1
            FROM [security].[Credentials]
            WHERE [Id] = @CredentialId
        )
        THROW 51017, 'Credential not found.', 1;

    BEGIN TRY

        INSERT INTO [monitoring].[HostInterfaces]
        (
            [HostId],
            [CredentialId],
            [Address],
            [Port],
            [InterfaceType],
            [IsPrimary]
        )
        OUTPUT INSERTED.[Id]
        VALUES
        (
            @HostId,
            @CredentialId,
            @Address,
            @Port,
            @InterfaceType,
            @IsPrimary
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51018, 'A primary interface of this type already exists for the host.', 1;

        THROW;

    END CATCH;
END;
GO