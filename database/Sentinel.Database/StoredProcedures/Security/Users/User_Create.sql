CREATE PROCEDURE [security].[User_Create]
    @Username NVARCHAR(128),
    @Email NVARCHAR(254),
    @DisplayName NVARCHAR(256),
    @PasswordHash NVARCHAR(512),
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Username = NULLIF(TRIM(@Username), N'');
    SET @Email = NULLIF(TRIM(@Email), N'');
    SET @DisplayName = NULLIF(TRIM(@DisplayName), N'');

    IF @Username IS NULL
        THROW 54001, 'Username is required.', 1;

    IF @Email IS NULL
        THROW 54002, 'Email is required.', 1;

    IF @DisplayName IS NULL
        THROW 54003, 'Display name is required.', 1;

    IF @PasswordHash IS NULL
        OR LEN(TRIM(@PasswordHash)) = 0
        THROW 54004, 'Password hash is required.', 1;

    IF @IsEnabled IS NULL
        THROW 54005, 'Enabled status is required.', 1;

    BEGIN TRY

        INSERT INTO [security].[Users]
        (
            [Username],
            [Email],
            [DisplayName],
            [PasswordHash],
            [IsEnabled]
        )
        OUTPUT INSERTED.[Id]
        VALUES
        (
            @Username,
            @Email,
            @DisplayName,
            @PasswordHash,
            @IsEnabled
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54006, 'Username or email already exists.', 1;

        THROW;

    END CATCH;
END;
GO