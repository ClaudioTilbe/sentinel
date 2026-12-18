CREATE PROCEDURE [monitoring].[HostInterface_Update]
    @Id BIGINT,
    @Address NVARCHAR(255),
    @Port INT,
    @CredentialId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Address = TRIM(@Address);

    IF @Address IS NULL OR LEN(@Address) = 0
        THROW 51011, 'Interface address is required.', 1;

    IF @Port IS NOT NULL
        AND @Port NOT BETWEEN 1 AND 65535
        THROW 51013, 'Invalid interface port.', 1;

    DECLARE @InterfaceType INT;

    SELECT
        @InterfaceType = [InterfaceType]
    FROM [monitoring].[HostInterfaces]
    WHERE [Id] = @Id;

    IF @InterfaceType IS NULL
        THROW 51019, 'Host interface not found.', 1;

    IF @InterfaceType = 1 AND @Port IS NOT NULL
        THROW 51014, 'ICMP interfaces cannot have a port.', 1;

    IF @InterfaceType = 1 AND @CredentialId IS NOT NULL
        THROW 51015, 'ICMP interfaces cannot have credentials.', 1;

    IF @CredentialId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1
            FROM [security].[Credentials]
            WHERE [Id] = @CredentialId
        )
        THROW 51017, 'Credential not found.', 1;

    UPDATE [monitoring].[HostInterfaces]
    SET
        [Address] = @Address,
        [Port] = @Port,
        [CredentialId] = @CredentialId
    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 51019, 'Host interface not found.', 1;
END;
GO