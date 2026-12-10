<?xml version="1.0" encoding="UTF-8"?>   <!--  <xsl:param name="fo-uri" as="xs:string" select="'file:/C:/Users/Eugenia/Desktop/BetaMesaheft/makepdf/out/edition-raw.fo'"/>-->
<xsl:stylesheet version="3.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:fo="http://www.w3.org/1999/XSL/Format"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:local="urn:local:edition-apparatus-boxes"
    exclude-result-prefixes="#all">
    
    <xsl:output method="xml" encoding="UTF-8" indent="no"/>
    
    <xsl:param name="fo-uri" as="xs:string" select="'file:/C:/Users/Eugenia/Desktop/BetaMesaheft/makepdf/out/edition-raw.fo'"/>
    <xsl:param name="area-tree-uri" as="xs:string" select="''"/>
    <xsl:param name="edition-font" as="xs:string" select="'Ludolfus'"/>
    <!-- 'boxes-only' or 'edition-and-boxes' -->
    <xsl:param name="output-mode" as="xs:string" select="'edition-and-boxes'"/>
    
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
    
    <xsl:variable name="area-tree" as="document-node()?">
        <xsl:choose>
            <xsl:when test="/*[local-name() = 'areaTree']">
                <xsl:sequence select="/"/>
            </xsl:when>
            <xsl:when test="normalize-space($area-tree-uri) != ''">
                <xsl:sequence select="local:resolve-doc($area-tree-uri)"/>
            </xsl:when>
        </xsl:choose>
    </xsl:variable>
    
    <xsl:variable name="master-ref" as="xs:string">
        <xsl:variable name="first-master"
            select="($fo-doc/fo:root/fo:layout-master-set/*/@master-name)[1]"/>
        <xsl:sequence select="if (normalize-space($first-master) != '') then string($first-master) else 'Aethiopica-master'"/>
    </xsl:variable>
    
    <xsl:variable name="page-viewports" select="$area-tree//*[local-name() = 'pageViewport']"/>
    
    <xsl:key name="app-fn-by-id"
        match="fo:footnote[fo:footnote-body[@role = 'apparatus'] or .//*[starts-with(@id, 'app_m_')]]"
        use=".//*[starts-with(@id, 'app_m_')]/@id"/>
    
    <xsl:function name="local:pv-app-ids" as="xs:string*">
        <xsl:param name="pv" as="element()"/>
        <xsl:sequence select="
            distinct-values(
            for $el in $pv//*[@prod-id or @id]
            return
            for $attr in ($el/@prod-id, $el/@id)
            return
            let $v := string($attr)
            return if (starts-with($v, 'app_m_')) then $v else ()
            )
            "/>
    </xsl:function>
    
    <xsl:function name="local:pv-page-num" as="xs:string">
        <xsl:param name="pv" as="element()"/>
        <xsl:param name="pos" as="xs:integer"/>
        <xsl:variable name="fmt" select="string(($pv/@formatted-number, $pv/@nr)[1])"/>
        <xsl:sequence select="if (normalize-space($fmt) != '') then $fmt else string($pos)"/>
    </xsl:function>
    
    <xsl:template match="/">
        <fo:root xmlns:fo="http://www.w3.org/1999/XSL/Format" font-family="{$edition-font}">
            <xsl:copy-of select="$fo-doc/fo:root/fo:layout-master-set"/>
            
            <xsl:if test="$output-mode != 'boxes-only'">
                <fo:page-sequence master-reference="{$master-ref}" font-family="{$edition-font}">
                    <fo:flow flow-name="xsl-region-body" font-family="{$edition-font}">
                        <xsl:apply-templates select="$fo-doc//fo:flow/*" mode="main-flow"/>
                    </fo:flow>
                </fo:page-sequence>
            </xsl:if>
            
            <fo:page-sequence master-reference="{$master-ref}" font-family="{$edition-font}">
                <fo:flow flow-name="xsl-region-body" font-family="{$edition-font}">
                    <xsl:for-each select="$page-viewports">
                        <xsl:variable name="pv-pos" as="xs:integer" select="position()"/>
                        <xsl:variable name="pv-apps" select="local:pv-app-ids(.)"/>
                        <xsl:variable name="page-num" select="local:pv-page-num(., $pv-pos)"/>
                        
                        <xsl:if test="exists($pv-apps)">
                            <!-- Separate box for this single page -->
                            <fo:block
                                role="apparatus-box"
                                id="app_box_p_{$page-num}"
                                border="0.75pt solid #444444"
                                background-color="#FAFAFA"
                                padding="2.5mm"
                                space-before="4mm"
                                space-after="4mm"
                                keep-together.within-page="always"
                                font-family="{$edition-font}"
                                font-size="8pt"
                                line-height="10.5pt"
                                text-align="left">
                                
                                <fo:block
                                    font-weight="bold"
                                    font-size="8.5pt"
                                    space-after="1.5mm"
                                    border-bottom="0.5pt solid #CCCCCC"
                                    padding-bottom="0.8mm"
                                    font-family="{$edition-font}">
                                    <xsl:value-of select="'Critical Apparatus — Page ' || $page-num"/>
                                </fo:block>
                                
                                <xsl:for-each select="$pv-apps">
                                    <xsl:variable name="mid" select="."/>
                                    <xsl:variable name="fn" select="key('app-fn-by-id', $mid, $fo-doc)[1]"/>
                                    <xsl:variable name="body" select="$fn/fo:footnote-body"/>
                                    <fo:block space-before="0.6mm" space-after="0.6mm" hyphenate="true" font-family="{$edition-font}">
                                        <xsl:apply-templates select="if ($body/fo:block) then $body/fo:block/node() else $body/node()" mode="copy-clean"/>
                                    </fo:block>
                                </xsl:for-each>
                                
                            </fo:block>
                        </xsl:if>
                    </xsl:for-each>
                </fo:flow>
            </fo:page-sequence>
        </fo:root>
    </xsl:template>
    
    <!-- Single-pass main flow: keep explanatory <fo:footnote>s intact; unwrap apparatus <fo:footnote>s -->
    <xsl:template match="@* | node()" mode="main-flow">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="main-flow"/>
        </xsl:copy>
    </xsl:template>
    
    <xsl:template match="fo:footnote[fo:footnote-body[@role = 'apparatus'] or .//*[starts-with(@id, 'app_m_')]]" mode="main-flow">
        <xsl:apply-templates select="fo:inline" mode="main-flow"/>
    </xsl:template>
    
    <!-- Clean copied nodes so duplicate @id attributes never collide in FOP -->
    <xsl:template match="@* | node()" mode="copy-clean">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()" mode="copy-clean"/>
        </xsl:copy>
    </xsl:template>
    
    <xsl:template match="@id" mode="copy-clean"/>
    
</xsl:stylesheet>
    