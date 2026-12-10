<?xml version="1.0" encoding="UTF-8"?>

<xsl:stylesheet version="3.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:fo="http://www.w3.org/1999/XSL/Format"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:local="urn:local:edition-scoped-notes"
    exclude-result-prefixes="#all">
    
    <xsl:output method="xml" encoding="UTF-8" indent="no"/>
    
    <xsl:param name="fo-uri" as="xs:string" select="''"/>
    <xsl:param name="edition-font" as="xs:string" select="'Ludolfus'"/>
    
    <xsl:function name="local:resolve-doc" as="document-node()?">
        <xsl:param name="uri" as="xs:string"/>
        <xsl:variable name="trimmed" select="normalize-space($uri)"/>
        <xsl:variable name="candidate" as="xs:string?">
            <xsl:choose>
                <xsl:when test="$trimmed = ''"/>
                <xsl:when test="matches($trimmed, '^[a-zA-Z][a-zA-Z0-9+.-]*:')">
                    <xsl:sequence select="iri-to-uri($trimmed)"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:sequence select="iri-to-uri('file:///' || translate($trimmed, '\', '/'))"/>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:sequence select="
            if (exists($candidate) and doc-available($candidate))
            then doc($candidate)
            else ()
            "/>
    </xsl:function>
    
    <xsl:variable name="fo-doc" as="document-node()?">
        <xsl:choose>
            <xsl:when test="/fo:root">
                <xsl:sequence select="/"/>
            </xsl:when>
            <xsl:when test="normalize-space($fo-uri) != ''">
                <xsl:sequence select="local:resolve-doc($fo-uri)"/>
            </xsl:when>
        </xsl:choose>
    </xsl:variable>
    
    <!-- Index note blocks by @id (e.g., _ednote_d2e110_body or note_m_...) -->
    <xsl:key name="note-block-by-id"
        match="fo:block[
        starts-with(@id, '_ednote_')
        or ends-with(@id, '_body')
        or starts-with(@id, 'note_m_')
        or @role = 'note'
        or @role = 'endnote'
        ]"
        use="@id"/>
    
    <xsl:function name="local:is-apparatus-node" as="xs:boolean">
        <xsl:param name="n" as="node()"/>
        <xsl:sequence select="
            exists($n/self::fo:footnote[
            fo:footnote-body[@role = 'apparatus']
            or .//*[
            starts-with(@id, 'app_m_')
            or contains(@id, '_appNote')
            or @internal-destination[contains(., '_appNote')]
            ]
            ])
            or exists($n/self::fo:block[
            @role = 'apparatus'
            or starts-with(@id, 'app_m_')
            or contains(@id, '_appNote')
            ])
            "/>
    </xsl:function>
    
    <xsl:function name="local:is-note-block" as="xs:boolean">
        <xsl:param name="b" as="element()"/>
        <xsl:sequence select="
            $b/self::fo:block
            and not(local:is-apparatus-node($b))
            and (
            starts-with($b/@id, '_ednote_')
            or ends-with($b/@id, '_body')
            or starts-with($b/@id, 'note_m_')
            or $b/@role = 'note'
            or $b/@role = 'endnote'
            )
            "/>
    </xsl:function>
    
    <!-- Find note blocks referenced inside a given scope element -->
    <xsl:function name="local:scoped-notes" as="element(fo:block)*">
        <xsl:param name="scope" as="element()"/>
        <xsl:variable name="dest-ids" select="
            distinct-values((
            $scope//@internal-destination/string(.),
            for $id in $scope//@id[starts-with(., 'note_m_')]/string(.)
            return ($id, $id || '_body')
            ))
            "/>
        <xsl:variable name="matched-by-ref" as="element(fo:block)*">
            <xsl:for-each select="$dest-ids">
                <xsl:sequence select="key('note-block-by-id', ., $fo-doc)"/>
            </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="direct-notes" select="$scope//fo:block[local:is-note-block(.)]"/>
        <xsl:sequence select="
            if (exists($matched-by-ref))
            then $matched-by-ref
            else $direct-notes
            "/>
    </xsl:function>
    
    <xsl:template match="/">
        <xsl:apply-templates select="$fo-doc/fo:root" mode="root-pass"/>
    </xsl:template>
    
    <xsl:template match="fo:root | fo:page-sequence | fo:flow" mode="root-pass">
        <xsl:copy>
            <xsl:apply-templates select="@*[local-name() != 'font-family']" mode="root-pass"/>
            <xsl:attribute name="font-family" select="$edition-font"/>
            <xsl:apply-templates select="node()" mode="main-flow"/>
        </xsl:copy>
    </xsl:template>
    
    <xsl:template match="@* | node()" mode="root-pass">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="root-pass"/>
        </xsl:copy>
    </xsl:template>
    
    <!-- Major top-level blocks inside fo:flow get their own scoped Notes block at the end -->
    <xsl:template match="fo:flow/fo:block[not(local:is-note-block(.))]" mode="main-flow">
        <xsl:variable name="notes" select="local:scoped-notes(.)"/>
        <xsl:copy>
            <xsl:apply-templates select="@*" mode="main-flow"/>
            <xsl:apply-templates select="node()" mode="main-flow"/>
            
            <xsl:if test="exists($notes)">
                <fo:block
                    break-before="page"
                    space-before="6mm"
                    padding-top="2mm"
                    border-top="0.75pt solid #444444"
                    font-family="{$edition-font}"
                    font-size="9pt"
                    line-height="11.5pt"
                    text-align="left">
                    <fo:block
                        font-weight="bold"
                        font-size="10pt"
                        space-after="2mm"
                        font-family="{$edition-font}">
                        Notes
                    </fo:block>
                    <xsl:for-each select="$notes">
                        <xsl:variable name="idx" select="position()"/>
                        <fo:block space-before="1mm" space-after="1mm" hyphenate="true" font-family="{$edition-font}">
                            <fo:inline font-weight="bold" font-family="{$edition-font}">
                                <xsl:value-of select="$idx || '. '"/>
                            </fo:inline>
                            <xsl:apply-templates select="node()" mode="note-content"/>
                        </fo:block>
                    </xsl:for-each>
                </fo:block>
            </xsl:if>
        </xsl:copy>
    </xsl:template>
    
    <!-- Remove note blocks from their original inline/source position so they appear only in scoped Notes -->
    <xsl:template match="fo:block[local:is-note-block(.)]" mode="main-flow"/>
    
    <!-- Keep apparatus footnotes intact for FOP bottom-of-page footnote area -->
    <xsl:template match="fo:footnote[local:is-apparatus-node(.)]" mode="main-flow">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="main-flow"/>
        </xsl:copy>
    </xsl:template>
    
    <!-- Strip footnote-body from non-apparatus footnotes -->
    <xsl:template match="fo:footnote[not(local:is-apparatus-node(.))]" mode="main-flow">
        <xsl:apply-templates select="node()[not(self::fo:footnote-body)]" mode="main-flow"/>
    </xsl:template>
    
    <xsl:template match="@* | node()" mode="main-flow">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="main-flow"/>
        </xsl:copy>
    </xsl:template>
    
    <!-- Drop duplicate leading number inline inside copied note bodies (e.g., <fo:inline font-weight="bold">1. </fo:inline>) -->
    <xsl:template match="fo:inline[@font-weight = 'bold'][matches(normalize-space(.), '^\d+\.\s*$')]" mode="note-content"/>
    
    <xsl:template match="@* | node()" mode="note-content">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="note-content"/>
        </xsl:copy>
    </xsl:template>
    
    <xsl:template match="@id" mode="note-content"/>
    
</xsl:stylesheet>