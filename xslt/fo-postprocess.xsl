<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="2.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:fo="http://www.w3.org/1999/XSL/Format"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    exclude-result-prefixes="#all">
    
    <xsl:output encoding="UTF-8" method="xml" indent="yes"/>
    
    <!-- Default identity copy -->
    <xsl:template match="@* | node()">
        <xsl:copy>
            <xsl:apply-templates select="@* | node()"/>
        </xsl:copy>
    </xsl:template>
    
    <!-- Group contiguous fo:footnote elements that carry role="apparatus" into one visual box -->
    <xsl:template match="*[fo:footnote/fo:footnote-body[@role = 'apparatus']]">
        <xsl:copy>
            <xsl:apply-templates select="@*"/>
            <xsl:for-each-group select="node()"
                group-adjacent="boolean(self::fo:footnote[fo:footnote-body[@role = 'apparatus']])">
                <xsl:choose>
                    <xsl:when test="current-grouping-key()">
                        <xsl:for-each select="current-group()">
                            <fo:footnote>
                                <xsl:apply-templates select="fo:inline"/>
                                <xsl:if test="position() = 1">
                                    <fo:footnote-body text-align="left" text-indent="0">
                                        <fo:block
                                            border="0.5pt solid #555555"
                                            padding="2mm"
                                            space-before="2mm"
                                            space-after="2mm"
                                            font-size="8pt"
                                            line-height="10.5pt">
                                            <fo:block
                                                font-weight="bold"
                                                font-size="8.5pt"
                                                space-after="1mm"
                                                keep-with-next.within-page="always">
                                                Critical Apparatus
                                            </fo:block>
                                            <xsl:for-each select="current-group()/fo:footnote-body[@role = 'apparatus']/*">
                                                <xsl:apply-templates select="."/>
                                            </xsl:for-each>
                                        </fo:block>
                                    </fo:footnote-body>
                                </xsl:if>
                            </fo:footnote>
                        </xsl:for-each>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:apply-templates select="current-group()"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:for-each-group>
        </xsl:copy>
    </xsl:template>
    
    <!-- Script normalization (Ethiopic & Arabic) -->
    <xsl:template match="text()">
        <xsl:choose>
            <xsl:when test="matches(., '\p{IsEthiopic}')">
                <xsl:value-of select="
                    replace(normalize-space(.), '᎓', '፡')
                    => replace('([rv])(\)\s+\()([abc]\))', '$1$3')
                    => replace(' ፡', '፡ ')
                    => replace('(\S{2})', '&#x200b;$1')
                    => replace('(&#x200b;(፡))', '$2')
                    => replace('(&#x200b;$)', '')
                    "/>
            </xsl:when>
            <xsl:when test="matches(., '\p{IsArabic}')">
                <xsl:value-of select="
                    replace(normalize-space(.), ',', '،')
                    => replace(';', '؛')
                    "/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="."/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>
    
</xsl:stylesheet>